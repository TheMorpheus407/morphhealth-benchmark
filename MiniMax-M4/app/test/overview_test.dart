import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('Wasser-Schnellerfassung schreibt einen Eintrag', (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;

    await tester.tap(find.text('250 ml'));
    await settle(tester);

    final logs = controller.app.nutrition.waterOn(today);
    expect(logs, hasLength(1));
    expect(logs.single.amountMl, 250);
    expect(controller.app.nutrition.day(today).waterMl, 250);
    expect(find.text('250 ml'), findsAtLeastNWidgets(2));
  });

  testWidgets('Gewicht und Symptom lassen sich aus der Übersicht erfassen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;

    final weightButton = find.text('Gewicht erfassen');
    await scrollTo(tester, weightButton);
    await tester.tap(weightButton);
    await settle(tester);
    await tester.enterText(fieldWithLabel('Gewicht'), '72.5');
    await tester.tap(find.text('Speichern'));
    await settle(tester);

    final weight = controller.app.weight.onDate(today);
    expect(weight, isNotNull);
    expect(weight!.kg, closeTo(72.5, 0.001));
    expect(find.text('72,5 kg'), findsWidgets);

    final symptomButton = find.text('Symptom erfassen');
    await scrollTo(tester, symptomButton);
    await tester.tap(symptomButton);
    await settle(tester);
    await tester.enterText(fieldWithLabel('Name des Symptoms'), 'Kopfschmerzen');
    await tester.tap(find.text('Speichern'));
    await settle(tester);

    final symptoms = controller.app.symptoms.onDate(today);
    expect(symptoms, hasLength(1));
    expect(symptoms.single.name, 'Kopfschmerzen');
    expect(symptoms.single.intensity, 5);
    expect(find.text('Kopfschmerzen'), findsWidgets);
  });

  testWidgets('Ausgeblendete Bereiche erscheinen nicht in der Übersicht',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);

    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
    final tile = find.widgetWithText(SwitchListTile, 'Ernährung');
    await scrollTo(tester, tile);
    await tester.tap(tile);
    await settle(tester);

    expect(controller.settings.isAreaVisible(Area.nutrition), isFalse);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.text('Eintrag erfassen'), findsNothing);
    expect(find.text('Gewicht erfassen'), findsOneWidget);

    // Der Bereich bleibt über die Navigationsleiste erreichbar.
    await openTab(tester, 'Ernährung');
    expect(find.text('Tagesübersicht'), findsOneWidget);
    expect(find.text('Eintrag hinzufügen'), findsOneWidget);
  });
}
