import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('Zyklus zeigt Kalender, Historie und erklärte Einschätzung',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      for (var i = 0; i < 4; i++) {
        final start = today.addDays(-(28 * (4 - i)) + 10);
        await controller.app.cycle.savePeriod(
          startDate: start,
          endDate: start.addDays(4),
          flow: FlowIntensity.medium,
        );
      }
    });

    await openTab(tester, 'Zyklus');
    final forecastTitle = find.text('Persönliche Einschätzung');
    await scrollTo(tester, forecastTitle);
    expect(forecastTitle, findsOneWidget);
    expect(find.text('Erwarteter Beginn'), findsOneWidget);
    expect(find.text('Verlauf'), findsWidgets);

    final why = find.text('Wie kommt diese Einschätzung zustande?');
    await scrollTo(tester, why);
    await tester.tap(why);
    await settle(tester);
    final explanation =
        find.textContaining('Grundlage sind 3 aufgezeichnete Zyklen');
    await scrollTo(tester, explanation);
    expect(explanation, findsOneWidget);
    expect(find.textContaining('keine Verhütungsmethode'), findsWidgets);

    final forecast = controller.app.cycle.forecast(on: today);
    expect(forecast.status, ForecastStatus.ok);
    expect(forecast.medianCycleLength, 28);
    expect(forecast.regularity, Regularity.regular);
    expect(forecast.daysUntilExpected, 10);
  });

  testWidgets('Einschätzung lässt sich in den Einstellungen abschalten',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      for (var i = 0; i < 3; i++) {
        final start = today.addDays(-(28 * (3 - i)) + 5);
        await controller.app.cycle.savePeriod(
          startDate: start,
          endDate: start.addDays(3),
        );
      }
      await controller.updateSettings(
        (s) => s.copyWith(cycleForecastEnabled: false),
      );
    });

    await openTab(tester, 'Zyklus');
    final disabled = find.text(
      'Die Einschätzung ist deaktiviert. '
      'Der Tracker wird als reines Tagebuch verwendet.',
    );
    await scrollTo(tester, disabled);
    expect(disabled, findsOneWidget);
    expect(find.text('Erwarteter Beginn'), findsNothing);
    expect(find.text('Wie kommt diese Einschätzung zustande?'), findsNothing);
  });

  testWidgets('Periode beginnen, beenden und Blutung dokumentieren',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    final tomorrow = today.addDays(1);

    await openTab(tester, 'Zyklus');
    final startHere = find.text('Periode beginnt hier');
    await scrollTo(tester, startHere);
    await tester.tap(startHere);
    await settle(tester);

    final started = controller.app.cycle.periodOn(today);
    expect(started, isNotNull);
    expect(started!.isOpen, isTrue);

    final bleeding = find.text('Blutung dokumentieren');
    await scrollTo(tester, bleeding);
    await tester.tap(bleeding);
    await settle(tester);
    await tester.tap(find.text('Stark'));
    await settle(tester);
    await scrollTo(tester, find.text('Speichern'));
    await tester.tap(find.text('Speichern'));
    await settle(tester);

    expect(controller.app.cycle.bleedingOn(today)?.intensity, FlowIntensity.heavy);

    controller.selectDate(tomorrow);
    await settle(tester);
    final endHere = find.text('Periode endet hier');
    await scrollTo(tester, endHere);
    await tester.tap(endHere);
    await settle(tester);

    final ended = controller.app.cycle.periodOn(today);
    expect(ended, isNotNull);
    expect(ended!.endDate, tomorrow);
    expect(ended.isOpen, isFalse);
    expect(ended.lengthInDays, 2);
  });
}
