import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/store.dart';
import 'package:morphhealth/history.dart';
import 'package:morphhealth/journal.dart';
import 'package:morphhealth/main.dart';
import 'package:morphhealth/shared.dart';
import 'package:morphhealth/trends.dart';

const end = '2024-05-31';

Document meal(String date, int number, Map<String, num> values) => {
  'id': 'm$number',
  'date': date,
  'time': '10:00',
  'meal': 'snack',
  'amount': 100,
  'unit': 'g',
  'food': {
    'id': 'f$number',
    'name': 'Test $number',
    'baseUnit': 'g',
    'source': 'custom',
    'nutrients': values,
  },
};

Future<void> showPage(
  WidgetTester tester,
  Widget home, {
  Document? doc,
  bool english = false,
  double scale = 1,
}) async {
  final data = doc ?? emptyDocument();
  if (english) data['settings']['language'] = 'en';
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 915);
  addTearDown(tester.view.reset);
  final model = AppModel(data, (_) async {});
  await tester.pumpWidget(
    ModelScope(
      model: model,
      child: MaterialApp(
        theme: journalTheme(),
        locale: Locale(english ? 'en' : 'de'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('de'), Locale('en')],
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'midnight and resume update today while preserving historical dates',
    (tester) async {
      var now = DateTime(2024, 3, 30, 23, 59, 59);
      await showPage(tester, JournalShell(now: () => now));
      JournalView page() =>
          tester.widget<JournalView>(find.byType(JournalView));
      expect(page().date, '2024-03-30');
      now = DateTime(2024, 3, 31);
      await tester.pump(const Duration(seconds: 1));
      expect(page().date, '2024-03-31');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = DateTime(2024, 4, 5, 14);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(page().date, '2024-04-05');
      page().onDate('2022-02-11');
      await tester.pump();
      now = DateTime(2024, 4, 6);
      await tester.pump(const Duration(hours: 10));
      expect(page().date, '2022-02-11');
    },
  );

  testWidgets('opens tabs lazily and retains filter and trend range', (
    tester,
  ) async {
    await showPage(tester, const JournalShell(), english: true);
    expect(find.byType(HistoryView, skipOffstage: false), findsNothing);
    expect(find.byType(TrendsView, skipOffstage: false), findsNothing);
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'headache');
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('28 days'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'headache',
    );
    await tester.tap(find.text('Trends'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
          .selected,
      {28},
    );
  });
  for (final english in [false, true]) {
    testWidgets(
      'distinguishes missing, zero and partial nutrient totals ($english)',
      (tester) async {
        final doc = emptyDocument();
        doc['meals'] = [
          meal(end, 1, {'kcal': 123}),
          meal(end, 2, {}),
          meal('2024-05-30', 3, {}),
          meal('2024-05-29', 4, {'kcal': 0}),
        ];
        await showPage(
          tester,
          Scaffold(
            body: TrendsView(date: end, onDate: (_) {}),
          ),
          doc: doc,
          english: english,
          scale: 2,
        );
        final partial = english
            ? '123 kcal · Partial total'
            : '123 kcal · Teilsumme';
        expect(find.textContaining(partial), findsWidgets);
        final rows = [
          partial,
          english ? 'Nutrient data unavailable' : 'Keine Nährwertangabe',
          '0 kcal',
          english ? 'No entry' : 'Kein Eintrag',
        ];
        for (final text in rows) {
          final target = find.text(text);
          for (var i = 0; i < 18 && target.evaluate().isEmpty; i++) {
            await tester.drag(find.byType(ListView), const Offset(0, -220));
            await tester.pumpAndSettle();
          }
          expect(target, findsWidgets);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
