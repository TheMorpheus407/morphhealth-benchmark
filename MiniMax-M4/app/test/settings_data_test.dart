import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/platform/platform_bridge.dart';
import 'package:morphhealth/ui/screens/app_shell.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

void main() {
  testWidgets('Sprache und Darstellung lassen sich umstellen', (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);

    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
    expect(find.text('Einstellungen'), findsOneWidget);

    await tester.tap(find.text('English'));
    await waitUntil(
      tester,
      () => find.text('Settings').evaluate().isNotEmpty,
    );
    expect(controller.settings.locale, 'en');

    await tester.tap(find.text('Dark'));
    await waitUntil(tester, () => controller.settings.theme == ThemeSetting.dark);

    // Die Einstellungen liegen als eigene Route über der Shell; die Helligkeit
    // der Shell lässt sich erst nach dem Zurückgehen auslesen.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    final shellContext = tester.element(find.byType(AppShell));
    expect(Theme.of(shellContext).brightness, Brightness.dark);
    expect(find.text('Overview'), findsWidgets);
    expect(find.text('Nutrition'), findsWidgets);
  });

  testWidgets('Export und Import über die Dokumentauswahl', (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    late String entryId;
    late String weightId;
    await runAsync(tester, () async {
      final food = await controller.app.nutrition.saveCustomFood(
        name: 'Haferflocken',
        per100g: <Nutrient, double>{Nutrient.energyKcal: 370},
      );
      final entry = await controller.app.nutrition.addEntry(
        food: food,
        quantity: 60,
        unit: QuantityUnit.g,
        meal: MealType.breakfast,
        date: today,
      );
      entryId = entry.id;
      final weight = await controller.app.weight.save(
        date: today,
        value: 71.5,
        unit: WeightUnit.kg,
      );
      weightId = weight.id;
    });

    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
    final exportTile = find.text('Daten exportieren');
    await scrollTo(tester, exportTile);
    await tester.tap(exportTile);
    await settle(tester);
    expect(find.text('Export speichern'), findsOneWidget);
    await tester.tap(find.text('Export speichern'));
    await waitUntil(tester, () => platform.saved.isNotEmpty);

    expect(platform.saved, hasLength(1));
    expect(platform.saved.single.name, 'morphhealth-export-${today.toIso()}.json');
    final document =
        jsonDecode(utf8.decode(platform.savedBytes.single)) as Map<String, Object?>;
    expect(document['format'], 'morphhealth.export');
    expect(document['version'], 1);
    expect(document['diary'], hasLength(1));
    expect(document['weights'], hasLength(1));
    expect(document['foods'], hasLength(1));

    // Bestand leeren und anschließend das Exportdokument importieren.
    await runAsync(tester, () async {
      await controller.app.nutrition.deleteEntry(entryId);
      await controller.app.weight.delete(weightId);
    });
    expect(controller.app.nutrition.entriesOn(today), isEmpty);

    platform.nextDocument = PickedDocument(
      name: platform.saved.single.name,
      bytes: platform.savedBytes.single,
      size: platform.savedBytes.single.length,
    );
    final importTile = find.text('Daten importieren');
    await scrollTo(tester, importTile);
    await tester.tap(importTile);
    await settle(tester);
    expect(find.text('Bestand ersetzen'), findsOneWidget);
    await tester.tap(find.text('Bestand ersetzen'));
    await waitUntil(
      tester,
      () => find.text('Ergebnis des Imports').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('OK'));
    await settle(tester);

    expect(controller.app.nutrition.entriesOn(today), hasLength(1));
    expect(controller.app.weight.entries(), hasLength(1));
    expect(controller.app.nutrition.customFoods(), hasLength(1));
  });

  testWidgets('Sicherung, Wiederherstellung und Löschen aller Daten',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    await runAsync(tester, () async {
      await controller.app.weight.save(
        date: today,
        value: 68.25,
        unit: WeightUnit.kg,
      );
      await controller.app.symptoms.save(
        name: 'Kopfschmerzen',
        intensity: 7,
        date: today,
      );
    });

    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);

    // Verschlüsselte Sicherung erstellen.
    final backupTile = find.text('Sicherung erstellen');
    await scrollTo(tester, backupTile);
    await tester.tap(backupTile);
    await settle(tester);
    await tester.enterText(fieldWithLabel('Passphrase'), 'geheim123');
    await tester.enterText(fieldWithLabel('Passphrase wiederholen'), 'geheim123');
    await tester.tap(find.text('Sicherung speichern'));
    await waitUntil(tester, () => platform.saved.isNotEmpty);

    expect(platform.saved, hasLength(1));
    expect(platform.saved.single.name, endsWith('.mhbak'));
    final backupText = utf8.decode(platform.savedBytes.single);
    expect(backupText, isNot(contains('Kopfschmerzen')));
    final envelope = jsonDecode(backupText) as Map<String, Object?>;
    expect(envelope['format'], 'morphhealth.backup');
    expect(envelope['cipher'], 'aes-256-gcm');

    // Alle Daten löschen.
    final deleteTile = find.text('Alle Daten löschen');
    await scrollTo(tester, deleteTile);
    await tester.tap(deleteTile);
    await settle(tester);
    await tester.enterText(fieldWithLabel('LÖSCHEN'), 'LÖSCHEN');
    await settle(tester);
    await tester.tap(find.text('Endgültig löschen'));
    await waitUntil(
      tester,
      () => controller.isOpen &&
          platform.resetCalls == 1 &&
          controller.app.weight.entries().isEmpty,
    );

    expect(platform.resetCalls, 1);
    expect(platform.lastDeleteJournal, isTrue);
    expect(controller.app.weight.entries(), isEmpty);
    expect(controller.app.symptoms.entries(), isEmpty);

    // Sicherung wiederherstellen.
    platform.nextDocument = PickedDocument(
      name: platform.saved.single.name,
      bytes: platform.savedBytes.single,
      size: platform.savedBytes.single.length,
    );
    final restoreTile = find.text('Sicherung wiederherstellen');
    await scrollTo(tester, restoreTile);
    await tester.tap(restoreTile);
    await settle(tester);
    await tester.enterText(fieldWithLabel('Passphrase der Sicherung'), 'geheim123');
    await tester.tap(find.text('Sicherung wiederherstellen').last);
    await waitUntil(
      tester,
      () => find.text('Ergebnis des Imports').evaluate().isNotEmpty,
    );
    await tester.tap(find.text('OK'));
    await settle(tester);

    expect(controller.app.weight.entries(), hasLength(1));
    expect(controller.app.symptoms.entries(), hasLength(1));
    expect(controller.app.symptoms.entries().single.intensity, 7);
  });
}
