import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/main.dart' as app;
import 'package:morphhealth/ui.dart';

class _Storage extends AndroidStorage {
  Json? saved;
  Json? exported;
  bool fail = false;
  @override
  Future<void> persist(Json doc) async {
    if (fail) throw const FormatException('bad');
    saved = doc;
  }

  @override
  Future<void> erase() async {
    saved = null;
  }

  @override
  Future<bool> export(Json document, String? pass) async {
    exported = document;
    return true;
  }

  @override
  Future<Json?> read(String? pass) async => exported;
}

Future<void> _tap(WidgetTester t, Finder f) async {
  if (f.evaluate().isEmpty && find.byType(ListView).evaluate().length == 1) {
    await t.dragUntilVisible(
      f,
      find.byType(ListView),
      const Offset(0, -300),
      maxIteration: 10,
    );
  }
  if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _mount(
  WidgetTester t,
  Journal j, {
  double scale = 1,
  double width = 411,
}) async {
  await t.binding.setSurfaceSize(Size(width, 914));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(
    app.MorphHealth(
      j,
      builder: (c, w) => MediaQuery(
        data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
        child: w!,
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Production entry point starts with empty native storage', (
    t,
  ) async {
    const channel = MethodChannel('morphhealth/storage');
    int reads = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      c,
    ) async {
      if (c.method == 'load') reads++;
      return null;
    });
    await app.main();
    await t.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('MorphHealth'), findsOneWidget);
    expect(find.text('Mein Tag'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Weight, conversion, history filter, correction, deletion', (
    t,
  ) async {
    final j = Journal(emptyDocument());
    await _mount(t, j);
    await _tap(t, find.byTooltip('Gewicht · Eintragen'));
    await t.enterText(find.byType(TextField), '72,5');
    await _tap(t, find.text('lb'));
    await _tap(t, find.text('Speichern'));
    expect(j.entries.single['kg'], 72.5);
    await _tap(t, find.byTooltip('Historie'));
    await t.enterText(find.byType(TextField), 'Gewicht');
    await t.pumpAndSettle();
    expect(find.text('1 Treffer'), findsOneWidget);
    await _tap(t, find.byType(EntryTile));
    await _tap(t, find.text('lb'));
    await t.enterText(find.byType(TextField), '160');
    await _tap(t, find.text('Speichern'));
    expect(j.entries.single['kg'], closeTo(72.5747792, 1e-8));
    await _tap(t, find.byType(EntryTile));
    await _tap(t, find.byTooltip('Löschen'));
    await _tap(t, find.text('Löschen'));
    expect(j.entries, isEmpty);
  });
  testWidgets('Combined day, note query, trends incl symptoms, older days', (
    t,
  ) async {
    final j = Journal(exampleDocument())..select(DateTime(2024, 4, 4));
    await _mount(t, j);
    await _tap(t, find.text('Tagesdetail'));
    expect(find.textContaining('277,5 kcal'), findsWidgets);

    await t.drag(find.byType(ListView), const Offset(0, -500));
    await t.pumpAndSettle();
    expect(find.text('68,5 kg'), findsOneWidget);
    expect(find.textContaining('Müdigkeit'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await _tap(t, find.byTooltip('Historie'));
    await t.enterText(find.byType(TextField), 'nachmittags');
    await t.pumpAndSettle();
    expect(find.text('1 Treffer'), findsOneWidget);
    await _tap(t, find.text('Gewicht'));
    expect(find.text('0 Treffer'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await _tap(t, find.text('Verlauf'));
    await _tap(t, find.text('28 Tage'));
    expect(find.text('Ø 277,5 kcal'), findsOneWidget);
    await _tap(t, find.text('Kalorien'));
    await _tap(t, find.text('Protein'));
    expect(find.text('Ø 9,75 g'), findsOneWidget);
    await _tap(t, find.text('Symptome'));
    expect(find.text('Ø 4 / 10'), findsOneWidget);
    await _tap(t, find.text('Gewicht'));
    expect(find.text('Ø 68,5 kg'), findsOneWidget);
    await _tap(t, find.widgetWithText(ChoiceChip, 'Zyklus'));
    expect(find.text('4 Tage erfasst'), findsOneWidget);
    await _tap(t, find.byTooltip('Vortag'));
    expect(j.date, '2024-04-03');
  });
  testWidgets('Settings, hide, change language, export, restore, erase', (
    t,
  ) async {
    final storage = _Storage();
    final j = Journal(exampleDocument(), storage: storage);
    await _mount(t, j);
    await _tap(t, find.byTooltip('Einstellungen'));
    await _tap(t, find.text('Zyklus'));
    expect(j.visible('cycle'), false);
    await _tap(t, find.text('English'));
    expect(find.text('Settings'), findsOneWidget);
    await _tap(t, find.text('lb'));
    await _tap(t, find.text('Create backup'));
    for (final f in [
      find.byType(TextField).first,
      find.byType(TextField).last,
    ]) {
      await t.enterText(f, 'very long password');
    }
    await _tap(t, find.text('Continue'));
    expect(storage.exported?['settings']['unit'], 'lb');
    await j.remove('a');
    await t.pumpAndSettle();
    await _tap(t, find.text('Restore backup'));
    await t.enterText(find.byType(TextField), 'very long password');
    await _tap(t, find.text('Continue'));
    await _tap(t, find.text('Replace'));
    expect(j.entries.length, 8);
    await _tap(t, find.byTooltip('Settings'));
    await _tap(t, find.text('Erase all data'));
    await _tap(t, find.text('Erase all'));
    expect(j.entries, isEmpty);
    expect(j.en, false);
    expect(storage.saved, isNull);
  });
  testWidgets('Narrow layout with large type on all tabs', (t) async {
    final j = Journal(exampleDocument())..select(DateTime(2024, 4, 4));
    await _mount(t, j, width: 320, scale: 1.75);
    for (final i in [1, 2, 3, 0]) {
      await _tap(t, find.byType(NavigationDestination).at(i));
    }
    await _tap(t, find.byTooltip('Einstellungen'));
    await _tap(t, find.text('English'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('My day'), findsOneWidget);
  });
  test('Document validation, failed storage and queue safety', () async {
    final d = exampleDocument();
    expect(validationError(d), isNull);
    expect(decodeDocument(utf8.encode(jsonEncode(d))), equals(d));
    for (final v in ['2024-02-31', '2024-13-01', '2024-00-01', '2023-02-29']) {
      expect(validDate(v), false);
    }
    expect(validDate('2024-02-29'), true);
    final bad = decodeDocument(utf8.encode(jsonEncode(d)));
    bad['entries'][0]['food']['nutrients']['kcal'] = double.infinity;
    expect(validationError(bad), isNotNull);
    final storage = _Storage()..fail = true;
    final j = Journal(d, storage: storage);
    expect(await j.remove('a'), false);
    expect(j.entries.length, 8);
    storage.fail = false;
    await Future.wait([j.remove('a'), j.remove('b'), j.remove('c')]);
    expect(j.entries.length, 5);
    expect(j.on('2024-04-04').length, 3);
  });

  test('Same minute order and queued preference edits are stable', () async {
    final j = Journal(emptyDocument());
    await Future.wait([
      for (final n in [64, 65])
        j.save({
          'id': 'w$n',
          'kind': 'weight',
          'date': '2024-01-02',
          'time': '12:00',
          'kg': n,
        }),
      j.setVisible('nutrition', false),
      j.setVisible('weight', false),
    ]);
    expect(j.on('2024-01-02').first['kg'], 65);
    expect(j.settings['visible'], ['cycle', 'symptoms']);
  });
  testWidgets('Find, correct and delete a symptom among 10000 entries', (
    t,
  ) async {
    final doc = emptyDocument();
    final first = DateTime(2018, 1, 1);
    doc['entries'] = [
      for (var i = 0; i < 10000; i++)
        <String, dynamic>{
          'id': 'e$i',
          'kind': 'symptom',
          'name': 'Müdigkeit',
          'date': iso(addDays(first, i ~/ 4)),
          'time': '1${i % 4}:00',
          'intensity': i % 11,
          'note': i == 57 ? 'Radtour' : '',
        },
    ];
    final j = Journal(doc)..select(DateTime(2018, 1, 15));
    await _mount(t, j);
    await _tap(t, find.byTooltip('Historie'));
    expect(find.text('10000 Treffer'), findsOneWidget);
    expect(find.byType(EntryTile).evaluate().length, lessThan(40));
    await t.enterText(find.byType(TextField), 'RADTOUR');
    await t.pumpAndSettle();
    expect(find.text('1 Treffer'), findsOneWidget);
    await _tap(t, find.byType(EntryTile));
    await t.enterText(find.byType(TextField).first, 'Mattigkeit');
    await _tap(t, find.text('Speichern'));
    expect(j.entries[57]['name'], 'Mattigkeit');
    await _tap(t, find.byType(EntryTile));
    await _tap(t, find.byTooltip('Löschen'));
    await _tap(t, find.text('Löschen'));
    expect(j.entries.length, 9999);
    expect(find.text('0 Treffer'), findsOneWidget);
  });
}
