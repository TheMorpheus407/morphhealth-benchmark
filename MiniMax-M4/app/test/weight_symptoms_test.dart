import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/ui/widgets/trend_chart.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('Gewicht zeigt aktuellen Wert, Verlauf, Liste und Einheit',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      for (var i = 9; i >= 0; i--) {
        await controller.app.weight.save(
          date: today.addDays(-i),
          value: 70 + (9 - i) * 0.1,
          unit: WeightUnit.kg,
        );
      }
    });

    await openTab(tester, 'Gewicht');
    expect(find.text('Aktuell'), findsOneWidget);
    expect(find.textContaining('70,9'), findsWidgets);
    expect(find.byType(TrendChart), findsOneWidget);

    final list = find.text('Einträge');
    await scrollTo(tester, list);
    expect(list, findsOneWidget);

    // Auf Pfund umstellen.
    await runAsync(
      tester,
      () => controller.updateSettings(
        (s) => s.copyWith(weightUnit: WeightUnit.lb),
      ),
    );
    expect(find.textContaining('156,3'), findsWidgets);

    // Verlauf auf sieben Tage umschalten.
    final sevenDays = find.text('7 Tage');
    await scrollTo(tester, sevenDays);
    await tester.tap(sevenDays);
    await settle(tester);
    expect(find.byType(TrendChart), findsOneWidget);
  });

  testWidgets('Gewichtseintrag lässt sich bearbeiten und löschen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(
      tester,
      () => controller.app.weight.save(
        date: today,
        value: 80,
        unit: WeightUnit.kg,
      ),
    );

    await openTab(tester, 'Gewicht');
    final tile = find.textContaining('80,0 kg').last;
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);
    expect(find.text('Gewicht bearbeiten'), findsOneWidget);

    await scrollTo(tester, fieldWithLabel('Gewicht'));
    await tester.enterText(fieldWithLabel('Gewicht'), '79,5');
    await scrollTo(tester, find.text('Speichern'));
    await tester.tap(find.text('Speichern'));
    await settle(tester);
    expect(controller.app.weight.onDate(today)!.kg, closeTo(79.5, 0.001));

    final edited = find.textContaining('79,5 kg').last;
    await scrollTo(tester, edited);
    await tester.tap(edited);
    await settle(tester);
    await tester.tap(find.byTooltip('Löschen'));
    await settle(tester);
    expect(find.text('Eintrag löschen?'), findsOneWidget);
    await tester.tap(find.text('Löschen').last);
    await settle(tester);
    expect(controller.app.weight.onDate(today), isNull);
  });

  testWidgets('Symptome lassen sich filtern und im Verlauf betrachten',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      for (var i = 0; i < 5; i++) {
        await controller.app.symptoms.save(
          name: 'Kopfschmerzen',
          intensity: 3 + i,
          date: today.addDays(-i),
        );
      }
      for (var i = 0; i < 3; i++) {
        await controller.app.symptoms.save(
          name: 'Müdigkeit',
          intensity: 6,
          date: today.addDays(-i),
          note: 'nach dem Mittagessen',
        );
      }
    });

    await openTab(tester, 'Symptome');
    expect(find.text('Kopfschmerzen'), findsWidgets);
    expect(find.text('Müdigkeit'), findsWidgets);

    final dropdown = find.byType(DropdownButtonFormField<String?>);
    await scrollTo(tester, dropdown);
    await tester.tap(dropdown);
    await settle(tester);
    await tester.tap(find.text('Müdigkeit').last);
    await settle(tester);

    final trend = find.text('Verlauf für Müdigkeit');
    await scrollTo(tester, trend);
    expect(trend, findsOneWidget);
    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('Kopfschmerzen'), findsNothing);
  });
}
