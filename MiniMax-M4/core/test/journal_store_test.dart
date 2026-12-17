import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:morphhealth_core/src/crypto/crypto.dart';
import 'package:morphhealth_core/src/model/cycle.dart';
import 'package:morphhealth_core/src/model/food.dart';
import 'package:morphhealth_core/src/model/nutrients.dart';
import 'package:morphhealth_core/src/model/record.dart';
import 'package:morphhealth_core/src/model/symptom.dart';
import 'package:morphhealth_core/src/storage/journal_store.dart';
import 'package:morphhealth_core/src/util/clock.dart';
import 'package:morphhealth_core/src/util/dates.dart';
import 'package:morphhealth_core/src/util/errors.dart';
import 'package:test/test.dart';

FoodItem _food(String id, String name) => FoodItem(
      id: id,
      name: name,
      source: FoodSource.custom,
      per100g: const <Nutrient, double>{Nutrient.energyKcal: 100},
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );

SymptomEntry _symptom(String id, String date, String name, {int intensity = 5}) =>
    SymptomEntry(
      id: id,
      name: name,
      intensity: intensity,
      date: LocalDate.parse(date),
      createdAt: DateTime.utc(2026, 1, 1),
      updatedAt: DateTime.utc(2026, 1, 1),
    );

void main() {
  late Directory dir;
  late Uint8List key;
  final crypto = CryptoService();
  final clock = FixedClock(DateTime.utc(2026, 6, 1, 12));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mh_store_test');
    key = crypto.newDataKey();
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Future<JournalStore> open() =>
      JournalStore.open(directory: dir, key: key, crypto: crypto, clock: clock);

  test('legt einen leeren Speicher an und öffnet ihn erneut', () async {
    final store = await open();
    expect(store.recordCount, 0);
    expect(store.file.existsSync(), isTrue);
    final header = jsonDecode(store.file.readAsLinesSync().first) as Map<String, Object?>;
    expect(header['format'], 'morphhealth.journal');
    expect(header['version'], 1);
    expect(header['cipher'], 'aes-256-gcm');
    await store.close();

    final reopened = await open();
    expect(reopened.recordCount, 0);
    expect(reopened.recoveryWarnings, isEmpty);
    await reopened.close();
  });

  test('speichert, aktualisiert und löscht Datensätze dauerhaft', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    await store.put(_symptom('s2', '2026-05-02', 'Müdigkeit', intensity: 8));
    expect(store.recordCount, 3);
    expect(store.lineCount, 3);
    expect(store.deadLines, 0);

    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen', intensity: 9));
    expect(store.recordCount, 3);
    expect(store.deadLines, 1);
    expect(store.byId<SymptomEntry>('s1')!.intensity, 9);

    expect(await store.delete('s2'), isTrue);
    expect(await store.delete('s2'), isFalse);
    expect(store.recordCount, 2);
    await store.close();

    final reopened = await open();
    expect(reopened.recordCount, 2);
    expect(reopened.byId<FoodItem>('f1')!.name, 'Haferflocken');
    expect(reopened.byId<SymptomEntry>('s1')!.intensity, 9);
    expect(reopened.byId<SymptomEntry>('s2'), isNull);
    expect(reopened.onDate<SymptomEntry>(RecordKind.symptom, LocalDate.parse('2026-05-01')),
        hasLength(1));
    expect(reopened.countsByDate(RecordKind.symptom), {'2026-05-01': 1});
    await reopened.close();
  });

  test('meldet einen falschen Schlüssel', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.close();

    final otherKey = crypto.newDataKey();
    await expectLater(
      JournalStore.open(directory: dir, key: otherKey, crypto: crypto, clock: clock),
      throwsA(isA<MorphHealthException>()
          .having((e) => e.code, 'code', ErrorCodes.wrongKey)),
    );
    await expectLater(
      JournalStore.open(
        directory: dir,
        key: Uint8List.fromList(List<int>.filled(31, 7)),
        crypto: crypto,
        clock: clock,
      ),
      throwsA(isA<MorphHealthException>()
          .having((e) => e.code, 'code', ErrorCodes.wrongKey)),
    );
  });

  test('erkennt eine veränderte Zeile, schneidet ab und behält frühere Daten', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    await store.put(_symptom('s2', '2026-05-02', 'Müdigkeit'));
    await store.close();

    // Ein Byte im Chiffretext der zweiten Datenzeile verändern.
    final lines = store.file.readAsLinesSync();
    expect(lines, hasLength(4));
    final broken = jsonDecode(lines[2]) as Map<String, Object?>;
    final ct = base64.decode(broken['ct'] as String);
    ct[ct.length - 3] = ct[ct.length - 3] ^ 0xff;
    broken['ct'] = base64.encode(ct);
    lines[2] = jsonEncode(broken);
    store.file.writeAsStringSync('${lines.join('\n')}\n');

    final reopened = await open();
    expect(reopened.recordCount, 1, reason: 'nur der erste Datensatz bleibt erhalten');
    expect(reopened.byId<FoodItem>('f1'), isNotNull);
    expect(reopened.recoveryWarnings.join(' '), contains('abgeschnitten'));
    await reopened.close();

    // Der Speicher bleibt nach der Wiederherstellung benutzbar.
    final again = await open();
    expect(again.recordCount, 1);
    await again.put(_symptom('s3', '2026-05-03', 'Krämpfe'));
    expect(again.recordCount, 2);
    await again.close();
    final third = await open();
    expect(third.recordCount, 2);
    expect(third.recoveryWarnings, isEmpty);
    await third.close();
  });

  test('erkennt eine unvollständige letzte Zeile', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    await store.close();

    final bytes = store.file.readAsBytesSync();
    store.file.writeAsBytesSync(bytes.sublist(0, bytes.length - 40));

    final reopened = await open();
    expect(reopened.recordCount, 1);
    expect(reopened.recoveryWarnings.join(' '), contains('unvollständige'));
    await reopened.close();
  });

  test('erkennt vertauschte Zeilen über die Hashkette', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    await store.put(_symptom('s2', '2026-05-02', 'Müdigkeit'));
    await store.close();

    final lines = store.file.readAsLinesSync();
    final swapped = <String>[lines[0], lines[2], lines[1], lines[3]];
    store.file.writeAsStringSync('${swapped.join('\n')}\n');

    final reopened = await open();
    // Die erste Datenzeile trägt jetzt die Sequenznummer 2 und wird verworfen;
    // damit endet die Datei nach der Kopfzeile.
    expect(reopened.recordCount, 0);
    expect(reopened.recoveryWarnings.join(' '), contains('abgeschnitten'));
    expect(reopened.file.readAsLinesSync(), hasLength(1));
    await reopened.close();
  });

  test('verhindert das Übertragen einer Zeile in einen anderen Speicher', () async {
    final storeA = await open();
    await storeA.put(_food('f1', 'Haferflocken'));
    await storeA.close();
    final lineA = storeA.file.readAsLinesSync()[1];

    final dirB = await Directory.systemTemp.createTemp('mh_store_b');
    addTearDown(() => dirB.delete(recursive: true));
    final storeB = await JournalStore.open(
      directory: dirB,
      key: key,
      crypto: crypto,
      clock: clock,
    );
    await storeB.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    await storeB.close();
    final linesB = storeB.file.readAsLinesSync();
    linesB.add(lineA);
    storeB.file.writeAsStringSync('${linesB.join('\n')}\n');

    final reopened = await JournalStore.open(
      directory: dirB,
      key: key,
      crypto: crypto,
      clock: clock,
    );
    expect(reopened.recordCount, 1, reason: 'die fremde Zeile wird verworfen');
    expect(reopened.byId<FoodItem>('f1'), isNull);
    await reopened.close();
  });

  test('ersetzt den gesamten Bestand und vergibt auf Wunsch eine neue Kennung', () async {
    final store = await open();
    await store.put(_food('f1', 'Haferflocken'));
    await store.put(_symptom('s1', '2026-05-01', 'Kopfschmerzen'));
    final oldStoreId = store.storeId;

    await store.replaceAll(<Record>[_symptom('s9', '2026-06-01', 'Schwindel')]);
    expect(store.recordCount, 1);
    expect(store.byId<FoodItem>('f1'), isNull);
    expect(store.storeId, oldStoreId);

    await store.wipe();
    expect(store.recordCount, 0);
    expect(store.storeId, isNot(oldStoreId));
    expect(store.deadLines, 0);
    await store.close();

    final reopened = await open();
    expect(reopened.recordCount, 0);
    expect(reopened.recoveryWarnings, isEmpty);
    await reopened.close();
  });

  test('verdichtet und behält den Inhalt', () async {
    final store = await open();
    String day(int i) => '2026-05-${((i % 28) + 1).toString().padLeft(2, '0')}';
    for (var i = 0; i < 50; i++) {
      await store.put(_symptom('s$i', day(i), 'Symptom $i'));
    }
    for (var i = 0; i < 20; i++) {
      await store.put(_symptom('s$i', day(i), 'Symptom $i', intensity: 7));
    }
    expect(store.deadLines, 20);
    final before = store.file.lengthSync();
    await store.compact();
    expect(store.deadLines, 0);
    expect(store.recordCount, 50);
    expect(store.file.lengthSync(), lessThan(before));
    await store.close();

    final reopened = await open();
    expect(reopened.recordCount, 50);
    expect(reopened.byId<SymptomEntry>('s7')!.intensity, 7);
    await reopened.close();
  });

  test('benachrichtigt Beobachter bei Änderungen', () async {
    final store = await open();
    var notifications = 0;
    store.addListener(() => notifications++);
    await store.put(_food('f1', 'Haferflocken'));
    await store.delete('f1');
    await store.delete('unbekannt');
    expect(notifications, 2);
    await store.close();
  });

  test('speichert Perioden und Blutungstage mit Datumsindex', () async {
    final store = await open();
    final period = Period(
      id: 'p1',
      startDate: LocalDate.parse('2026-04-01'),
      endDate: LocalDate.parse('2026-04-05'),
      createdAt: DateTime.utc(2026, 4, 1),
      updatedAt: DateTime.utc(2026, 4, 5),
    );
    final bleeding = BleedingDay(
      id: 'b1',
      date: LocalDate.parse('2026-04-02'),
      intensity: FlowIntensity.heavy,
      periodId: 'p1',
      createdAt: DateTime.utc(2026, 4, 2),
      updatedAt: DateTime.utc(2026, 4, 2),
    );
    await store.put(period);
    await store.put(bleeding);
    await store.close();

    final reopened = await open();
    expect(reopened.ofKind<Period>(RecordKind.period), hasLength(1));
    expect(
      reopened.onDate<BleedingDay>(RecordKind.bleeding, LocalDate.parse('2026-04-02')).single.intensity,
      FlowIntensity.heavy,
    );
    await reopened.close();
  });
}
