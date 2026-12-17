import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/store.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/shared.dart';
import 'package:morphhealth/entries.dart';

void main() {
  test('Serializes updates to independent visibility switches', () async {
    final m = AppModel(emptyDocument(), (_) async {});
    await Future.wait([
      m.preferences({
        'visible': {'weight': false},
      }),
      m.preferences({
        'visible': {'cycle': false},
      }),
    ]);
    expect(m.settings['visible'], {
      'weight': false,
      'cycle': false,
      'nutrition': true,
      'symptoms': true,
    });
  });
  testWidgets('Caffeine-only day shows the recorded amount in the overview', (
    tester,
  ) async {
    final d = emptyDocument();
    d['drinks'] = [
      {
        'id': 'c',
        'date': dateKey(DateTime.now()),
        'time': '09:00',
        'kind': 'caffeine',
        'amount': 75,
      },
    ];
    final m = AppModel(d, (_) async {});
    await tester.pumpWidget(JournalApp(model: m));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('75 mg Koffein'), 140);
    expect(find.text('75 mg Koffein'), findsOneWidget);
  });
  test(
    'Publishes successful writes in order and recovers after failure',
    () async {
      final gate = Completer<void>();
      int calls = 0;
      final m = AppModel(emptyDocument(), (doc) async {
        calls++;
        if (calls == 1) await gate.future;
        if (calls == 2) throw StateError('disk');
      });
      final first = m.preferences({'language': 'en'});
      final failed = expectLater(
        m.preferences({'online': true}),
        throwsStateError,
      );
      final last = m.preferences({'weightUnit': 'lb'});
      gate.complete();
      await first;
      await failed;
      await last;
      expect(m.en, true);
      expect(m.settings['online'], false);
      expect(m.settings['weightUnit'], 'lb');
    },
  );
  test(
    'Day details include recorded bleeding across the selected interval',
    () {
      final d = emptyDocument();
      d['periods'] = [
        {
          'id': 'p',
          'date': '2026-04-03',
          'end': '2026-04-07',
          'flow': 'medium',
          'note': '',
        },
      ];
      final m = AppModel(d, (_) async {});
      expect(journalEntries(m, on: '2026-04-05').single.data['id'], 'p');
      expect(journalEntries(m, on: '2026-04-08'), isEmpty);
    },
  );
  testWidgets(
    'German dashboard, visibility, English switch, history and day views',
    (tester) async {
      final d = emptyDocument();
      d['symptoms'] = [
        {
          'id': 's',
          'date': dateKey(DateTime.now()),
          'time': '10:05',
          'name': 'Müdigkeit',
          'intensity': 4,
          'note': 'Nachmittag',
        },
      ];
      final m = AppModel(d, (_) async {});
      await tester.pumpWidget(JournalApp(model: m));
      await tester.pumpAndSettle();
      expect(find.text('Mein Journal'), findsOneWidget);
      await tester.tap(find.byTooltip('Bereiche anpassen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zyklus'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Zyklus'), findsNothing);
      await tester.tap(find.text('Historie'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'nachm');
      await tester.pumpAndSettle();
      expect(find.text('Müdigkeit'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Schmerz');
      await tester.pumpAndSettle();
      expect(find.text('Müdigkeit'), findsNothing);
      await tester.tap(find.text('Verlauf'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28 Tage'));
      await tester.pumpAndSettle();
      expect(find.text('28 Tage'), findsOneWidget);
      await tester.tap(find.byTooltip('Einstellungen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deutsch'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English').last);
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Journal'));
      await tester.pumpAndSettle();
      expect(find.text('My journal'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Combined day view'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Combined day view'));
      await tester.pumpAndSettle();
      expect(find.text('Day details'), findsOneWidget);
      expect(find.text('Cycle'), findsOneWidget);
    },
  );
  testWidgets('Search 10,000 dated records and open a matching editor', (
    tester,
  ) async {
    final doc = emptyDocument();
    doc['symptoms'] = List.generate(
      10000,
      (i) => <String, dynamic>{
        'id': 's$i',
        'name': 'Symptom $i',
        'note': '',
        'intensity': i % 11,
        'date': dateKey(DateTime.utc(2020, 1, 1 + i ~/ 5)),
        'time': '12:00',
      },
    );
    final m = AppModel(doc, (_) async {});
    await tester.pumpWidget(JournalApp(model: m));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Historie'));
    await tester.pumpAndSettle();
    expect(find.text('10000 Treffer'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Symptom 9876');
    await tester.pumpAndSettle();
    expect(find.text('1 Treffer'), findsOneWidget);
    await tester.tap(find.widgetWithText(ListTile, 'Symptom 9876'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Symptom 9876'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await m.replace(emptyDocument());
    await tester.pumpAndSettle();
    expect(find.text('Mein Journal'), findsOneWidget);
    await tester.tap(find.text('Historie'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(find.text('0 Treffer'), findsOneWidget);
  });
}
