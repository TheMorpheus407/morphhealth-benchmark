import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/cycle.dart';
import 'package:morphhealth/shared.dart';
import 'package:morphhealth/trackers.dart';

Map<String, dynamic> _period(String start, {String flow = 'medium'}) => {
  'id': start,
  'date': start,
  'end': start,
  'flow': flow,
};

Map<String, dynamic> _document({
  List<Map<String, dynamic>> periods = const [],
}) => {
  'periods': periods,
  'symptoms': <Map<String, dynamic>>[],
  'weights': <Map<String, dynamic>>[],
  'settings': {'forecastEnabled': true, 'weightUnit': 'kg', 'language': 'de'},
};

Future<AppModel> _open(
  WidgetTester tester,
  Widget home, {
  Map<String, dynamic>? document,
  Size size = const Size(412, 915),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final model = AppModel(document ?? _document(), (_) async {});
  await tester.pumpWidget(
    ModelScope(
      model: model,
      child: MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('de'), Locale('en')],
        locale: Locale(model.en ? 'en' : 'de'),
        theme: journalTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return model;
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();
  final finder = find.text(label);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      180,
      scrollable: find.byType(Scrollable).first,
    );
  }
  final target = finder.last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  test('uses only observed, non-spotting starts, ignoring later records', () {
    final base = _document(
      periods: [
        _period('2024-03-30'),
        _period('2024-05-01'),
        _period('2024-01-31'),
        _period('2024-02-29'),
        _period('2024-03-15', flow: 'spotting'),
      ],
    );
    final result = cycleForecast(base, '2024-04-10');
    expect(result['intervals_days'], [29, 30]);
    expect(result['median_days'], 30);
    expect(result['last_start'], '2024-03-30');
    expect(result['expected_start'], '2024-04-29');
    expect(result['range_start'], '2024-04-28');
    expect(result['range_end'], '2024-04-29');
    expect(result['status'], 'estimated');
    final past = cycleForecast(base, '2024-04-30');
    expect(past['status'], 'past_window');
    expect(past['expected_start'], '2024-04-29');
  });
  test('limits history to six recent intervals and handles an outlier', () {
    final doc = _document(
      periods: [
        for (final day in [0, 10, 20, 50, 80, 110, 140, 190, 220])
          _period(cycleDayKey(DateTime.utc(2024).add(Duration(days: day)))),
      ],
    );
    final result = cycleForecast(
      doc,
      cycleDayKey(DateTime.utc(2024).add(const Duration(days: 221))),
    );
    expect(result['intervals_days'], [30, 30, 30, 30, 50, 30]);
    expect(result['median_days'], 30);
  });
  test('sparse history, diary-only mode and calendar validity', () {
    final doc = _document(
      periods: [_period('2024-01-10'), _period('2024-01-30')],
    );
    expect(cycleForecast(doc, '2024-01-09')['last_start'], isNull);
    expect(cycleForecast(doc, '2024-01-15')['status'], 'insufficient_history');
    expect(cycleForecast(doc, '2024-01-30')['intervals_days'], [20]);
    doc['settings']['forecastEnabled'] = false;
    final result = cycleForecast(doc, '2024-01-30');
    expect(result['status'], 'disabled');
    expect(result['expected_start'], isNull);
    expect(() => cycleForecast(doc, '2023-02-29'), throwsFormatException);
    expect(() => cycleForecast(doc, '2023-2-02'), throwsFormatException);
    expect(() => cycleForecast(doc, '0000-01-01'), throwsFormatException);
    final late = _document(
      periods: [_period('9999-11-30'), _period('9999-12-31')],
    );
    expect(cycleForecast(late, '9999-12-31')['status'], 'outside_calendar');
  });

  testWidgets('calendar saves a period and symptom in the selected day', (
    tester,
  ) async {
    final model = await _open(tester, const CyclePage(date: '2024-03-22'));
    await _tap(tester, 'Periode');
    await _tap(tester, 'Leicht');
    await _tap(tester, 'Speichern');
    expect(model.rows('periods').single, containsPair('end', '2024-03-22'));
    expect(model.rows('periods').single['flow'], 'light');
    await _tap(tester, 'Symptom');
    await tester.enterText(find.byType(TextFormField).first, 'Kopfschmerz');
    await _tap(tester, 'Speichern');
    final symptom = model.rows('symptoms').single;
    expect(symptom['date'], '2024-03-22');
    expect(symptom['name'], 'Kopfschmerz');
    await _tap(tester, 'Kopfschmerz · 5/10');
    await tester.enterText(find.byType(TextFormField).first, 'Migräne');
    await _tap(tester, 'Speichern');
    expect(model.rows('symptoms').single['name'], 'Migräne');
    await _tap(tester, 'Migräne · 5/10');
    await _tap(tester, 'Eintrag löschen');
    await _tap(tester, 'Löschen');
    expect(model.rows('symptoms'), isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'weight entry converts pounds, can switch display, edit and delete',
    (tester) async {
      final model = await _open(tester, const WeightPage(date: '2024-02-29'));
      await _tap(tester, 'Eintragen');
      await _tap(tester, 'lb');
      await tester.enterText(find.byType(TextFormField), '150,5');
      await _tap(tester, 'Speichern');
      expect(
        model.rows('weights').single['kg'],
        closeTo(150.5 * 0.45359237, 0.000001),
      );
      await _tap(tester, 'lb');
      expect(model.settings['weightUnit'], 'lb');
      expect(find.text('150,5 lb'), findsWidgets);
      await _tap(tester, 'Bearbeiten');
      await tester.enterText(find.byType(TextFormField), '151');
      await _tap(tester, 'Speichern');
      expect(
        model.rows('weights').single['kg'],
        closeTo(151 * 0.45359237, 0.000001),
      );
      await _tap(tester, 'Bearbeiten');
      await _tap(tester, 'Eintrag löschen');
      await _tap(tester, 'Löschen');
      expect(model.rows('weights'), isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'selects a named symptom and switches the history range in English',
    (tester) async {
      final doc = _document();
      doc['settings']['language'] = 'en';
      doc['symptoms'] = [
        {
          'id': 'a',
          'date': '2024-03-22',
          'time': '10:00',
          'name': 'Headache',
          'intensity': 4,
        },
        {
          'id': 'b',
          'date': '2024-03-20',
          'time': '10:00',
          'name': 'Fatigue',
          'intensity': 7,
        },
        {
          'id': 'c',
          'date': '2024-03-20',
          'time': '08:00',
          'name': 'Fatigue',
          'intensity': 5,
        },
      ];
      await _open(tester, const SymptomPage(date: '2024-03-22'), document: doc);
      await _tap(tester, 'Headache');
      await _tap(tester, 'Fatigue');
      await _tap(tester, '28 days');
      expect(find.text('Fatigue · 7/10'), findsOneWidget);
      expect(find.text('Fatigue · 5/10'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Mar 20, 2024: 6')), findsOneWidget);
    },
  );

  for (final (page, add) in <(Widget, String)>[
    (const CyclePage(date: '2024-03-22'), 'Periode'),
    (const WeightPage(date: '2024-03-22'), 'Bearbeiten'),
    (const SymptomPage(date: '2024-03-22'), 'Symptom eintragen'),
  ]) {
    testWidgets(
      'reads and edits ${page.runtimeType} on a narrow phone with large text',
      (tester) async {
        final doc = _document(
          periods: [_period('2024-01-29'), _period('2024-02-29')],
        );
        doc['weights'] = [
          {'id': 'w', 'date': '2024-03-22', 'kg': 70.7},
        ];
        doc['symptoms'] = [
          {
            'id': 's',
            'date': '2024-03-22',
            'time': '10:00',
            'name': 'Vorübergehende Erschöpfung am Nachmittag',
            'intensity': 7,
          },
        ];
        await _open(
          tester,
          page,
          document: doc,
          scale: 2,
          size: const Size(360, 800),
        );
        await _tap(tester, add);
        await tester.drag(find.byType(ListView).last, const Offset(0, -650));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(BackButton).first);
        await tester.pumpAndSettle();
        for (var i = 0; i < 8; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -430));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
