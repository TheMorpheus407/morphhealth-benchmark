import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:morphhealth_core/morphhealth_core.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late Uint8List key;
  late MorphHealth app;
  late MhCli cli;
  final crypto = CryptoService();
  final clock = FixedClock(DateTime.utc(2026, 12, 3, 16, 18));

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mh_cli_test');
    key = crypto.newDataKey();
    app = await MorphHealth.open(
      dataDir: dir,
      key: key,
      clock: clock,
      crypto: crypto,
    );
    cli = MhCli(app: app);
  });

  tearDown(() async {
    await app.close();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  Map<String, Object?> dataOf(Map<String, Object?> response) {
    expect(response['ok'], isTrue, reason: jsonEncode(response));
    return response['data']! as Map<String, Object?>;
  }

  Map<String, Object?> errorOf(Map<String, Object?> response) {
    expect(response['ok'], isFalse);
    return response['error']! as Map<String, Object?>;
  }

  test('describe beschreibt Formate und liefert ein importierbares Beispiel',
      () async {
    final response = await cli.handle(<String, Object?>{
      'request_id': 'd1',
      'op': 'describe',
    });
    expect(response['request_id'], 'd1');
    final data = dataOf(response);
    expect(data['nutrients'], hasLength(31));
    expect((data['ops']! as Map<String, Object?>).keys,
        containsAll(MhCli.supportedOps));
    expect(data['formats'], isA<Map<String, Object?>>());
    final example = data['example_import_document']! as Map<String, Object?>;
    expect(example['format'], ExportService.format);
    expect(example['version'], ExportService.version);

    // Das Beispiel muss sich importieren lassen.
    final imported = await cli.handle(<String, Object?>{
      'request_id': 'd2',
      'op': 'portable.import',
      'document': example,
      'confirm_replace': true,
    });
    final report = dataOf(imported);
    expect(report['replaced'], isTrue);
    expect(report['total_imported'], 8, reason: 'acht Datensätze ohne Einstellungen');
    expect(report['total_rejected'], 0);
    expect(report['settings_replaced'], isTrue);
    expect((report['imported']! as Map<String, Object?>)['diary'], 1);
    expect(app.store.recordCount, 9, reason: '8 Datensätze plus Einstellungen');
  });

  test('portable.export verlangt die Bestätigung und liefert das Dokument',
      () async {
    final denied = await cli.handle(<String, Object?>{
      'request_id': 1,
      'op': 'portable.export',
    });
    expect(errorOf(denied)['code'], ErrorCodes.ackRequired);
    expect(denied['request_id'], 1, reason: 'Zahlen bleiben erhalten');

    final allowed = await cli.handle(<String, Object?>{
      'request_id': 'e1',
      'op': 'portable.export',
      'ack_plaintext': true,
    });
    final document = dataOf(allowed);
    expect(document['format'], ExportService.format);
    expect(document['version'], ExportService.version);
    expect(document['exported_at'], '2026-12-03T16:18:00Z');
    expect(document['settings'], isA<Map<String, Object?>>());
    expect(document['foods'], isEmpty);
  });

  test('portable.import verlangt die Bestätigung', () async {
    final denied = await cli.handle(<String, Object?>{
      'request_id': 'i1',
      'op': 'portable.import',
      'document': app.export.exampleDocument(),
    });
    expect(errorOf(denied)['code'], ErrorCodes.ackRequired);

    final missing = await cli.handle(<String, Object?>{
      'request_id': 'i2',
      'op': 'portable.import',
      'confirm_replace': true,
    });
    expect(errorOf(missing)['code'], ErrorCodes.invalidInput);

    final invalid = await cli.handle(<String, Object?>{
      'request_id': 'i3',
      'op': 'portable.import',
      'confirm_replace': true,
      'document': <String, Object?>{'format': 'etwas.anderes'},
    });
    expect(errorOf(invalid)['code'], ErrorCodes.importInvalid);

    final tooNew = await cli.handle(<String, Object?>{
      'request_id': 'i4',
      'op': 'portable.import',
      'confirm_replace': true,
      'document': <String, Object?>{
        'format': ExportService.format,
        'version': 99,
      },
    });
    expect(errorOf(tooNew)['code'], ErrorCodes.unsupportedVersion);
  });

  test('Import verwirft ungültige Datensätze mit Hinweis', () async {
    final document = app.export.exampleDocument();
    final diary = List<Object?>.of(document['diary']! as List<Object?>);
    diary.add(<String, Object?>{
      'id': 'kaputt',
      'food_id': 'x',
      // food_name fehlt
      'quantity': 10,
      'unit': 'g',
      'meal': 'breakfast',
      'date': '2026-01-15',
    });
    diary.add('kein Objekt');
    document['diary'] = diary;
    document['unbekanntes_feld'] = <Object?>[1, 2, 3];

    final response = await cli.handle(<String, Object?>{
      'request_id': 'i5',
      'op': 'portable.import',
      'confirm_replace': true,
      'document': document,
    });
    final report = dataOf(response);
    expect(report['total_imported'], 8);
    expect(report['total_rejected'], 2);
    expect((report['rejected']! as Map<String, Object?>)['diary'], 2);
    expect((report['warnings']! as List<Object?>).join(' '),
        contains('unbekanntes_feld'));
  });

  test('nutrition.day liefert die Angaben der Anwendung', () async {
    await cli.handle(<String, Object?>{
      'request_id': 'i',
      'op': 'portable.import',
      'confirm_replace': true,
      'document': app.export.exampleDocument(),
    });

    final response = await cli.handle(<String, Object?>{
      'request_id': 'n1',
      'op': 'nutrition.day',
      'date': '2026-01-15',
    });
    final data = dataOf(response);
    expect(data['date'], '2026-01-15');
    final summary = data['summary']! as Map<String, Object?>;
    expect(summary['energy_kcal'], closeTo(223.2, 1e-6));
    expect(summary['protein_g'], closeTo(8.1, 1e-6));
    expect(summary['water_ml'], closeTo(250, 1e-6));
    expect(summary['caffeine_mg'], closeTo(90, 1e-6));
    expect(summary['entries'], 1);
    expect(data['entries'], hasLength(1));
    final totals = data['totals']! as Map<String, Object?>;
    final nutrients = totals['nutrients']! as Map<String, Object?>;
    expect(nutrients.keys, hasLength(31));
    expect(nutrients['energy_kcal'], closeTo(223.2, 1e-6));
    expect(nutrients['vitamin_a'], isNull, reason: 'unbekannt bleibt null');
    final coverage = totals['coverage']! as Map<String, Object?>;
    expect(coverage['entries'], 1);
    expect((coverage['known']! as Map<String, Object?>)['energy_kcal'], 1);
    final goals = data['goals']! as Map<String, Object?>;
    expect(goals['water_ml'], 2000);
    final progress = data['goal_progress']! as Map<String, Object?>;
    expect(progress['water_ml'], closeTo(0.125, 1e-6));

    final missing = await cli.handle(<String, Object?>{
      'request_id': 'n2',
      'op': 'nutrition.day',
      'date': 'kein-datum',
    });
    expect(errorOf(missing)['code'], ErrorCodes.invalidInput);
  });

  test('cycle.forecast wertet die eigene Historie aus', () async {
    // Drei Perioden mit 28, 30 und 29 Tagen Abstand.
    final starts = <String>['2026-09-01', '2026-09-29', '2026-10-29', '2026-11-27'];
    for (var i = 0; i < starts.length; i++) {
      await app.cycle.savePeriod(
        startDate: LocalDate.parse(starts[i]),
        endDate: LocalDate.parse(starts[i]).addDays(4),
      );
    }

    final response = await cli.handle(<String, Object?>{
      'request_id': 'c1',
      'op': 'cycle.forecast',
      'on': '2026-12-03',
    });
    final data = dataOf(response);
    expect(data['status'], 'ok');
    expect(data['regularity'], isNotNull);
    expect(data['periods_recorded'], 4);
    expect(data['cycles_analyzed'], 3);
    final lengths = data['cycle_length_days']! as Map<String, Object?>;
    expect(lengths['median'], closeTo(29, 1e-6));
    expect(lengths['min'], 28);
    expect(lengths['max'], 30);
    expect(data['expected_start'], '2026-12-26');
    expect(data['cycle_day'], 7);
    final window = data['window']! as Map<String, Object?>;
    expect(window['start'], isNotNull);
    expect(window['end'], isNotNull);
    final explanation = data['explanation']! as Map<String, Object?>;
    expect(explanation['de'], contains('keine Diagnose'));
    expect(explanation['en'], contains('not a diagnosis'));

    // Ohne Aufzeichnungen: kein Ergebnis.
    final empty = await MorphHealth.open(
      dataDir: await Directory.systemTemp.createTemp('mh_cli_empty'),
      key: crypto.newDataKey(),
      clock: clock,
      crypto: crypto,
    );
    addTearDown(() async {
      await empty.close();
    });
    final emptyResponse = await MhCli(app: empty).handle(<String, Object?>{
      'request_id': 'c2',
      'op': 'cycle.forecast',
      'on': '2026-12-03',
    });
    expect(dataOf(emptyResponse)['status'], 'no_data');
    expect(dataOf(emptyResponse)['confidence'], 'none');
  });

  test('cycle.forecast meldet Überfälligkeit', () async {
    await app.cycle.savePeriod(
      startDate: LocalDate.parse('2026-08-01'),
      endDate: LocalDate.parse('2026-08-05'),
    );
    await app.cycle.savePeriod(
      startDate: LocalDate.parse('2026-08-29'),
      endDate: LocalDate.parse('2026-09-02'),
    );
    final response = await cli.handle(<String, Object?>{
      'request_id': 'c3',
      'op': 'cycle.forecast',
      'on': '2026-11-01',
    });
    final data = dataOf(response);
    expect(data['status'], 'overdue');
    expect(data['expected_start'], '2026-09-26');
    expect(data['next_expected_start'], '2026-10-24');
    expect((data['days_until_expected']! as num) < 0, isTrue);
  });

  test('food.search und food.lookup ohne konfigurierten Ursprung', () async {
    final food = await app.nutrition.saveCustomFood(
      name: 'Haferflocken',
      per100g: const <Nutrient, double>{Nutrient.energyKcal: 372},
    );
    expect(food.name, 'Haferflocken');

    final search = await cli.handle(<String, Object?>{
      'request_id': 's1',
      'op': 'food.search',
      'q': 'hafer',
      'page': 1,
    });
    final data = dataOf(search);
    expect(data['online_used'], isFalse);
    expect(data['online_skipped'], 'not_configured');
    expect(data['local'], hasLength(1));

    final lookup = await cli.handle(<String, Object?>{
      'request_id': 'l1',
      'op': 'food.lookup',
      'barcode': '20003166',
    });
    expect(errorOf(lookup)['code'], ErrorCodes.onlineDisabled);

    final invalidPage = await cli.handle(<String, Object?>{
      'request_id': 's2',
      'op': 'food.search',
      'q': 'hafer',
      'page': 0,
    });
    expect(errorOf(invalidPage)['code'], ErrorCodes.invalidInput);

    final emptyQuery = await cli.handle(<String, Object?>{
      'request_id': 's3',
      'op': 'food.search',
      'q': '   ',
    });
    expect(errorOf(emptyQuery)['code'], ErrorCodes.invalidInput);
  });

  test('deaktivierte Online-Suche wird gemeldet', () async {
    await app.settings.update((current) => current.copyWith(onlineSearchEnabled: false));
    final response = await cli.handle(<String, Object?>{
      'request_id': 's4',
      'op': 'food.search',
      'q': 'hafer',
      'page': 1,
    });
    final data = dataOf(response);
    expect(data['online_allowed'], isFalse);
    expect(data['online_skipped'], 'not_configured');
  });

  test('unbekannte Operationen und fehlerhafte Zeilen', () async {
    final unknown = await cli.handle(<String, Object?>{
      'request_id': 'x1',
      'op': 'gibtsnicht',
    });
    expect(errorOf(unknown)['code'], ErrorCodes.unknownOp);
    expect((errorOf(unknown)['details']! as Map<String, Object?>)['supported'],
        MhCli.supportedOps);

    final noOp = await cli.handle(<String, Object?>{'request_id': 'x2'});
    expect(errorOf(noOp)['code'], ErrorCodes.invalidRequest);

    final noRequestId = await cli.handleLine('{"op":"describe"}');
    expect(noRequestId!['ok'], isFalse);
    expect(noRequestId['request_id'], isNull);

    final invalidJson = await cli.handleLine('kein json');
    expect(invalidJson!['ok'], isFalse);
    expect(errorOf(invalidJson)['code'], ErrorCodes.invalidRequest);

    final notAnObject = await cli.handleLine('[1,2,3]');
    expect(notAnObject!['ok'], isFalse);

    expect(await cli.handleLine('   '), isNull);
  });

  test('Export und Import ergeben denselben Bestand (frische Installation)',
      () async {
    await app.nutrition.saveCustomFood(
      name: 'Haferflocken',
      brand: 'Testmarke',
      per100g: const <Nutrient, double>{
        Nutrient.energyKcal: 372,
        Nutrient.protein: 13.5,
        Nutrient.iron: 4.3,
      },
    );
    final food = app.nutrition.allFoods().first;
    await app.nutrition.addEntry(
      food: food,
      quantity: 60,
      unit: QuantityUnit.g,
      meal: MealType.breakfast,
      date: LocalDate.parse('2026-12-01'),
      time: '08:00',
    );
    await app.nutrition.addWater(date: LocalDate.parse('2026-12-01'), amountMl: 500);
    await app.nutrition.addCaffeine(
      date: LocalDate.parse('2026-12-01'),
      amountMg: 80,
      label: 'Espresso',
    );
    await app.cycle.savePeriod(
      startDate: LocalDate.parse('2026-11-01'),
      endDate: LocalDate.parse('2026-11-05'),
      flow: FlowIntensity.medium,
      notes: 'Notiz',
    );
    await app.weight.save(
      date: LocalDate.parse('2026-12-01'),
      value: 72.4,
      unit: WeightUnit.kg,
    );
    await app.symptoms.save(
      name: 'Kopfschmerzen',
      intensity: 6,
      date: LocalDate.parse('2026-12-01'),
      time: '20:00',
      note: 'abends',
    );
    await app.settings.update(
      (current) => current.copyWith(
        goals: const Goals(waterMl: 2500, energyKcal: 2200),
        weightUnit: WeightUnit.lb,
        locale: 'en',
      ),
    );

    final exportResponse = await cli.handle(<String, Object?>{
      'request_id': 'e',
      'op': 'portable.export',
      'ack_plaintext': true,
    });
    final document = dataOf(exportResponse);

    final target = await Directory.systemTemp.createTemp('mh_cli_target');
    addTearDown(() async {
      if (await target.exists()) await target.delete(recursive: true);
    });
    final restored = await MorphHealth.open(
      dataDir: target,
      key: crypto.newDataKey(),
      clock: clock,
      crypto: crypto,
    );
    addTearDown(() async {
      await restored.close();
    });
    final importResponse = await MhCli(app: restored).handle(<String, Object?>{
      'request_id': 'i',
      'op': 'portable.import',
      'confirm_replace': true,
      'document': document,
    });
    final report = dataOf(importResponse);
    expect(report['total_rejected'], 0);

    expect(restored.recordCounts(), app.recordCounts());
    expect(restored.settings.settings.locale, 'en');
    expect(restored.settings.settings.weightUnit, WeightUnit.lb);
    expect(restored.settings.settings.goals.waterMl, 2500);
    expect(restored.nutrition.allFoods().single.brand, 'Testmarke');
    expect(
      restored.nutrition.day(LocalDate.parse('2026-12-01')).totals.valueOf(
            Nutrient.energyKcal,
          ),
      closeTo(223.2, 1e-6),
    );
    expect(restored.cycle.periods().single.notes, 'Notiz');
    expect(restored.cycle.bleedingDays(), hasLength(5));
    expect(restored.weight.onDate(LocalDate.parse('2026-12-01'))!.kg, closeTo(72.4, 1e-6));
    expect(restored.symptoms.onDate(LocalDate.parse('2026-12-01')).single.intensity, 6);

    // Erneuter Export aus dem Zielbestand ist inhaltlich identisch.
    final reExport = await MhCli(app: restored).handle(<String, Object?>{
      'request_id': 'e2',
      'op': 'portable.export',
      'ack_plaintext': true,
    });
    final second = dataOf(reExport);
    for (final collection in ExportService.collections.keys) {
      expect(
        jsonEncode(second[collection]),
        jsonEncode(document[collection]),
        reason: 'Sammlung $collection unterscheidet sich',
      );
    }
    expect(jsonEncode(second['settings']), jsonEncode(document['settings']));
  });

  test('verschlüsselte Sicherung: falsche Passphrase und Wiederherstellung',
      () async {
    await app.nutrition.saveCustomFood(
      name: 'Joghurt',
      per100g: const <Nutrient, double>{Nutrient.energyKcal: 60},
    );
    final envelope = await app.export.sealBackup(
      passphrase: 'korrektes-pferd-batterie',
      iterations: 1000,
    );
    expect(envelope['format'], 'morphhealth.backup');
    expect(envelope['cipher'], 'aes-256-gcm');
    expect((envelope['kdf']! as Map<String, Object?>)['iterations'], 1000);
    expect(envelope['plaintext_format'], 'morphhealth.export');
    // Der Klartext darf nicht im Umschlag stehen.
    expect(jsonEncode(envelope), isNot(contains('Joghurt')));

    await expectLater(
      app.export.restoreBackup(
        envelope: envelope,
        passphrase: 'falsche-passphrase',
      ),
      throwsA(isA<MorphHealthException>()
          .having((e) => e.code, 'code', ErrorCodes.backupWrongPassphrase)),
    );

    final target = await Directory.systemTemp.createTemp('mh_cli_backup');
    addTearDown(() async {
      if (await target.exists()) await target.delete(recursive: true);
    });
    final restored = await MorphHealth.open(
      dataDir: target,
      key: crypto.newDataKey(),
      clock: clock,
      crypto: crypto,
    );
    addTearDown(() async {
      await restored.close();
    });
    final report = await restored.export.restoreBackup(
      envelope: envelope,
      passphrase: 'korrektes-pferd-batterie',
    );
    expect(report.replaced, isTrue);
    expect(restored.nutrition.allFoods().single.name, 'Joghurt');

    await expectLater(
      restored.export.restoreBackup(
        envelope: envelope,
        passphrase: 'falsche-passphrase',
      ),
      throwsA(isA<MorphHealthException>()
          .having((e) => e.code, 'code', ErrorCodes.backupWrongPassphrase)),
    );
    await expectLater(
      restored.export.sealBackup(passphrase: 'kurz'),
      throwsA(isA<MorphHealthException>()
          .having((e) => e.code, 'code', ErrorCodes.invalidInput)),
    );
  });

  test('Löschen des gesamten Bestands', () async {
    await app.nutrition.saveCustomFood(name: 'Test', per100g: const <Nutrient, double>{});
    expect(app.store.recordCount, greaterThan(1));
    final before = app.store.storeId;
    await app.deleteAllData();
    expect(app.store.recordCount, 1, reason: 'nur die Einstellungen bleiben');
    expect(app.nutrition.allFoods(), isEmpty);
    expect(app.store.storeId, isNot(before));
    expect(app.settings.settings.locale, 'de');
  });
}
