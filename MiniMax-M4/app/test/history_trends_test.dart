import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/ui/widgets/trend_chart.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('Historie filtert nach Text und Bereich', (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      final food = await controller.app.nutrition.saveCustomFood(
        name: 'Haferflocken',
        per100g: <Nutrient, double>{Nutrient.energyKcal: 370},
      );
      await controller.app.nutrition.addEntry(
        food: food,
        quantity: 60,
        unit: QuantityUnit.g,
        meal: MealType.breakfast,
        date: today,
      );
      await controller.app.nutrition.addWater(date: today, amountMl: 250);
      await controller.app.weight.save(
        date: today.addDays(-1),
        value: 70,
        unit: WeightUnit.kg,
      );
      await controller.app.symptoms.save(
        name: 'Kopfschmerzen',
        intensity: 4,
        date: today.addDays(-3),
      );
      await controller.app.cycle.savePeriod(
        startDate: today.addDays(-20),
        endDate: today.addDays(-16),
      );
    });

    await tester.tap(find.byTooltip('Historie'));
    await settle(tester);
    expect(find.text('Historie'), findsOneWidget);
    expect(find.text('5 Treffer'), findsOneWidget);
    expect(find.textContaining('Haferflocken'), findsWidgets);

    await tester.enterText(
      fieldWithLabel('Suchbegriff, z. B. Lebensmittel oder Symptom'),
      'Hafer',
    );
    await settle(tester);
    expect(find.textContaining('1 Treffer'), findsOneWidget);
    expect(find.textContaining('1 Filter aktiv'), findsOneWidget);

    await tester.tap(find.text('Filter zurücksetzen'));
    await settle(tester);
    expect(find.text('5 Treffer'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Gewicht'));
    await settle(tester);
    expect(find.textContaining('1 Treffer'), findsOneWidget);
    expect(find.text('Kopfschmerzen'), findsNothing);

    await tester.tap(find.widgetWithText(FilterChip, 'Symptome'));
    await settle(tester);
    expect(find.textContaining('2 Treffer'), findsOneWidget);
    expect(find.text('Kopfschmerzen'), findsOneWidget);
  });

  testWidgets('Verläufe zeigen Kennzahlen, Diagramm und Tageswerte',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      for (var i = 0; i < 10; i++) {
        await controller.app.weight.save(
          date: today.addDays(-i),
          value: 70 + i * 0.1,
          unit: WeightUnit.kg,
        );
      }
      for (var i = 0; i < 3; i++) {
        await controller.app.nutrition.addWater(
          date: today.addDays(-i),
          amountMl: 500,
        );
      }
    });

    await tester.tap(find.byTooltip('Verläufe'));
    await settle(tester);
    expect(find.text('Verläufe'), findsOneWidget);
    expect(find.byType(TrendChart), findsOneWidget);
    expect(find.text('Mittelwert'), findsOneWidget);

    // Auf das Gewicht umschalten.
    final metric = dropdownWithLabel('Größe');
    await scrollTo(tester, metric);
    await tester.tap(metric);
    await settle(tester);
    await tester.tap(find.text('Gewicht').last);
    await settle(tester);
    expect(find.text('7 Tage mit Daten'), findsOneWidget);
    expect(find.byType(TrendChart), findsOneWidget);

    // Auf 28 Tage umschalten.
    final fourWeeks = find.text('28 Tage');
    await scrollTo(tester, fourWeeks);
    await tester.tap(fourWeeks);
    await settle(tester);
    expect(find.text('10 Tage mit Daten'), findsOneWidget);

    final values = find.text('Tageswerte');
    await scrollTo(tester, values);
    expect(values, findsOneWidget);
  });
}
