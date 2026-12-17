import 'dart:math';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/cycle_ui.dart';
import 'package:morphhealth/ui.dart';
import 'package:morphhealth/cycle.dart';

Json _period(String start, {String flow = 'medium', Json? days, String? end}) =>
    {
      'kind': 'period',
      'id': start,
      'date': start,
      'time': '00:00',
      'end': end ?? start,
      'flow': flow,
      'flows': ?days,
      'note': '',
    };

List<Json> _history(List<int> intervals, {String start = '2024-01-01'}) {
  final entries = [_period(start)];
  var day = dateOf(start);
  for (final n in intervals) {
    day = addDays(day, n);
    entries.add(_period(iso(day)));
  }
  return entries;
}

void main() {
  test('Calendar differences are civil days across leap days and DST', () {
    expect(calendarDays('2024-02-28', '2024-03-01'), 2);
    expect(calendarDays('2025-03-01', '2025-04-01'), 31);
    expect(calendarDays('2025-10-25', '2025-10-27'), 2);
  });

  test('No fixed cycle length before a personal interval is known', () {
    for (final entries in [
      <Json>[],
      [_period('2024-01-01')],
    ]) {
      final result = forecast(entries, '2024-01-25');
      expect(result['status'], 'insufficient');
      expect(result['expected'], isNull);
      expect(result['length_days'], isNull);
      expect(result['cycle_day'], entries.isEmpty ? isNull : 25);
    }
    final first = forecast(_history([33]), '2024-02-03');
    expect(first['quality'], 'preliminary');
    expect(first['expected'], '2024-03-07');
    expect(first['cycle_day'], 1);
  });

  test(
    'As-of date excludes future starts, later flow edits and other kinds',
    () {
      final entries = _history([27, 24]);
      final previous = forecast(entries, '2024-02-21');
      final observed = [
        {'kind': 'water', 'date': '2024-01-12'},
        _period('2024-03-20'),
        ...entries.reversed,
      ];
      expect(forecast(observed, '2024-02-21'), previous);
      final open = _period('2024-02-22', flow: 'spotting')..['end'] = null;
      final before = forecast([...observed, open], '2024-02-25');
      open['flows'] = {'2024-02-26': 'heavy'};
      expect(forecast([...observed, open], '2024-02-25'), before);
      expect(forecast([...observed, open], '2024-02-26')['cycle_day'], 1);
    },
  );

  test('Spotting alone never resets the cycle, leading days are skipped', () {
    final entries = [
      _period('2024-01-02'),
      _period('2024-01-15', flow: 'spotting'),
      _period(
        '2024-01-28',
        end: '2024-01-31',
        days: {
          '2024-01-28': 'spotting',
          '2024-01-29': 'spotting',
          '2024-01-30': 'heavy',
        },
      ),
    ];
    expect(periodFlow(entries.last, '2024-01-29'), 'spotting');
    expect(periodFlow(entries.last, '2024-01-31'), 'medium');
    final f = forecast(entries, '2024-02-02');
    expect(f['last_start'], '2024-01-30');
    expect(f['intervals'], [28]);
    expect(f['spotting_only'], 1);
    expect(f['cycle_day'], 4);
    expect(forecast(entries, '2024-01-29')['start_count'], 1);
  });

  test('Regular histories yield personal, narrower and inclusive windows', () {
    for (final length in [22, 27, 31, 39]) {
      final entries = _history(List.filled(6, length));
      final String today = entries.last['date'];
      final f = forecast(entries, today);
      expect(f['status'], 'upcoming');
      expect(f['quality'], 'stable');
      expect(f['length_days'], length);
      expect(calendarDays(today, f['expected']), length);
      expect(calendarDays(f['earliest'], f['latest']), 4);
      expect(forecast(entries, f['earliest'])['status'], 'window');
      expect(forecast(entries, f['latest'])['status'], 'window');
      final passed = forecast(entries, '2026-01-01');
      expect(passed['status'], 'elapsed');
      expect(passed['expected'], f['expected']);
    }
  });

  test('Missed record does not double estimate and is explained', () {
    final entries = _history([30, 30, 30, 30, 30, 60]);
    final f = forecast(entries, entries.last['date']);
    expect(f['excluded_indices'], [5]);
    expect(f['length_days'], 30);
    expect(f['explanation']['de'], contains('ausgelassen'));
    expect(f['explanation']['en'], contains('left out'));
    entries.removeAt(1);
    final edited = forecast(entries, entries.last['date']);
    expect(edited['excluded_indices'], [0, 4]);
    expect(edited['length_days'], 30);
  });

  test('Irregular histories and trends adapt the estimate', () {
    final uneven = _history([28, 35, 29, 21, 33, 24]);
    final variable = forecast(uneven, uneven.last['date']);
    expect(variable['quality'], 'variable');
    expect(
      calendarDays(variable['earliest'], variable['latest']),
      greaterThan(8),
    );
    final rise = _history([26, 28, 30, 32]);
    final fall = _history([32, 30, 28, 26]);
    final longer = forecast(rise, rise.last['date']);
    final shorter = forecast(fall, fall.last['date']);
    expect(longer['trend'], 'longer');
    expect(shorter['trend'], 'shorter');
    expect(longer['length_days'], greaterThan(30));
    expect(shorter['length_days'], lessThan(28));
  });

  test(
    'Forecast ignores distant intervals, bounds windows and sorts dates',
    () {
      final random = Random(1977);
      for (var trial = 0; trial < 100; trial++) {
        final intervals = List.generate(15, (_) => 1 + random.nextInt(90));
        final entries = _history(intervals, start: '1900-01-01');
        final String today = entries.last['date'];
        final f = forecast(entries, today);
        expect(f['intervals'], intervals.sublist(3));
        expect(calendarDays(today, f['earliest']), greaterThanOrEqualTo(1));
        expect(
          calendarDays(f['earliest'], f['expected']),
          greaterThanOrEqualTo(0),
        );
        expect(
          calendarDays(f['expected'], f['latest']),
          greaterThanOrEqualTo(0),
        );
        expect(f['start_count'], 16);
        entries.shuffle(random);
        expect(forecast(entries, today), f);
      }
      final far = forecast([
        _period('2100-12-01'),
        _period('2100-12-31'),
      ], '2100-12-31');
      expect(far['expected'], '2101-01-30');
    },
  );
  Future<void> calendar(
    WidgetTester tester,
    Journal j, {
    double scale = 1,
    double width = 412,
  }) async {
    tester.view.physicalSize = Size(width, 890);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      JournalScope(
        journal: j,
        child: MaterialApp(
          locale: Locale(j.en ? 'en' : 'de'),
          supportedLocales: const [Locale('en'), Locale('de')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const Scaffold(body: CycleTab()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'DE calendar creates an entry, sets daily flow, closes and deletes',
    (tester) async {
      final j = Journal(emptyDocument());
      await calendar(tester, j);
      await tester.tap(find.text('Periode').last);
      await tester.pumpAndSettle();
      expect(find.text('Dauert noch an'), findsOneWidget);
      await tester.tap(find.text('Stark'));
      await tester.enterText(find.byType(TextField), 'Eintrag');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(j.periods.single['flow'], 'heavy');
      expect(j.periods.single['note'], 'Eintrag');
      expect(j.periods.single['end'], isNull);
      await tester.tap(find.text('Spotting').last);
      await tester.pumpAndSettle();
      expect(periodFlow(j.periods.single, j.date), 'spotting');
      await tester.ensureVisible(find.text('An diesem Tag beenden'));
      await tester.tap(find.text('An diesem Tag beenden'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beenden'));
      await tester.pumpAndSettle();
      expect(j.periods.single['end'], j.date);
      await tester.tap(find.byTooltip('Periode bearbeiten'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Periode löschen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Löschen'));
      await tester.pumpAndSettle();
      expect(j.periods, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'EN planning explanation, diary mode and month context for symptoms',
    (tester) async {
      final j = Journal(emptyDocument());
      await j.configure({'language': 'en'});
      for (final n in [-56, -28, 0]) {
        await j.save(_period(iso(addDays(j.day, n))));
      }
      await calendar(tester, j);
      expect(find.text('Next period'), findsOneWidget);
      await tester.tap(find.byTooltip('How is the estimate calculated?'));
      await tester.pumpAndSettle();
      expect(find.text('Intervals in days'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('Diary only'), findsOneWidget);
      expect(j.settings['forecast'], false);
      j.select(DateTime(2012, 3, 31));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(j.date, '2012-02-29');
      await tester.tap(find.text('19'));
      await tester.pumpAndSettle();
      expect(j.date, '2012-02-19');
      await tester.tap(find.text('Symptom').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Example');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(j.on('2012-02-19').single['name'], 'Example');
      expect(find.textContaining('Example'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Narrow scaled calendar respects month bounds', (tester) async {
    final j = Journal(exampleDocument());
    j.select(DateTime(1900));
    await calendar(tester, j, scale: 2, width: 320);
    await tester.tap(find.byTooltip('Vorheriger Monat'));
    await tester.pumpAndSettle();
    expect(j.date, '1900-01-01');
    j.select(DateTime(2100, 12, 31));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nächster Monat'));
    await tester.pumpAndSettle();
    expect(j.date, '2100-12-31');
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Edit dates, prevent overlap and confirm discarded daily values',
    (tester) async {
      final j = Journal(emptyDocument())..select(DateTime(2012, 5, 4));
      await j.save(
        _period('2012-05-04', end: '2012-05-09', days: {'2012-05-09': 'light'}),
      );
      await j.save(_period('2012-05-26'));
      await calendar(tester, j);
      await tester.tap(find.byTooltip('Periode bearbeiten'));
      await tester.pumpAndSettle();
      Future<void> pick(String field, String day) async {
        await tester.tap(find.text(field));
        await tester.pumpAndSettle();
        await tester.tap(find.text(day).last);
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
      }

      await pick('Beginn', '3');
      await pick('Letzter Tag', '27');
      expect(find.textContaining('Überschneidung'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Speichern'),
            )
            .onPressed,
        isNull,
      );
      await pick('Letzter Tag', '8');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      expect(find.text('Zeitraum ändern?'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(j.periods.first['end'], '2012-05-09');
      await tester.tap(find.text('Speichern'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Speichern').last);
      await tester.pumpAndSettle();
      expect(j.periods.first['date'], '2012-05-03');
      expect(j.periods.first['end'], '2012-05-08');
      expect(j.periods.first['flows'], isNull);
      expect(validationError(j.document), isNull);
    },
  );
}
