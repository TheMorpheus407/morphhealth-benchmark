import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/ui/screens/food_detail_screen.dart';
import 'package:morphhealth/ui/screens/food_editor_screen.dart';
import 'package:morphhealth/ui/screens/goals_screen.dart';
import 'package:morphhealth/ui/widgets/common.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

/// Eingabefeld der obersten Route mit einer bestimmten Beschriftung.
Finder topField(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == label,
    );

/// Nährwertfeld der ersten Bezugsgröße zu einem Anzeigenamen.
///
/// Der Lebensmittel-Editor zeigt die Bezugsgrößen in fester Reihenfolge
/// (100 g, 100 ml, Portion). Die erste Zeile eines Nährstoffs gehört daher
/// immer zur Bezugsgröße 100 g.
Finder nutrientField(String label) {
  final row =
      find.ancestor(of: find.text(label), matching: find.byType(Row)).first;
  return find.descendant(of: row, matching: find.byType(TextField));
}

Future<void> setNutrient(
  WidgetTester tester,
  String label,
  String value,
) async {
  final field = nutrientField(label);
  await revealIn(tester, field, list: find.byType(ListView));
  await tester.enterText(field, value);
}

/// Wartet, bis eine Route wieder geschlossen ist.
Future<void> waitForClosed(WidgetTester tester, Type screen) async {
  await waitUntil(tester, () => find.byType(screen).evaluate().isEmpty);
}

/// Lässt eine Erfolgsmeldung ausblenden.
///
/// Die Meldung erscheint am unteren Rand des jeweils aktuellen Bildschirms
/// und würde dort liegende Schaltflächen verdecken.
Future<void> dismissSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await settle(tester);
}

void main() {
  testWidgets('Tagesziele setzen, anzeigen und einzeln entfernen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);

    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
    final settingsList = find.byType(ListView);
    final noGoal = find.text('Kein Ziel gesetzt');
    await revealIn(tester, noGoal, list: settingsList);
    expect(noGoal, findsOneWidget);

    final edit = find.text('Ziele bearbeiten');
    await revealIn(tester, edit, list: settingsList);
    await tester.tap(edit);
    await settle(tester);
    expect(find.byType(GoalsScreen), findsOneWidget);
    final list = find.byType(ListView);

    // Ungültige Eingaben werden abgelehnt und nicht gespeichert.
    await tester.enterText(topField('Wasser (ml)'), 'abc');
    final save = find.text('Speichern');
    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await settle(tester);
    expect(
      find.text('Bitte eine Zahl größer 0 eingeben oder das Feld leeren.'),
      findsOneWidget,
    );
    expect(controller.settings.goals.waterMl, isNull);

    // Gültige Werte speichern.
    await tester.enterText(topField('Wasser (ml)'), '2000');
    await tester.enterText(topField('Kalorien (kcal)'), '2100');
    await tester.enterText(topField('Protein (g)'), '120');
    await tester.enterText(topField('Kohlenhydrate (g)'), '250');
    await tester.enterText(topField('Fett (g)'), '70');
    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await waitUntil(tester, () => controller.settings.goals.waterMl == 2000);
    await waitForClosed(tester, GoalsScreen);

    expect(controller.settings.goals.energyKcal, 2100);
    expect(controller.settings.goals.proteinG, 120);
    expect(controller.settings.goals.carbohydratesG, 250);
    expect(controller.settings.goals.fatG, 70);

    // Die Einstellungen zeigen die gesetzten Ziele.
    final waterRow = find.text('2.000 ml');
    await revealIn(tester, waterRow, list: find.byType(ListView));
    expect(waterRow, findsOneWidget);

    // Die Ernährung zeigt für jedes Ziel einen Fortschrittsbalken.
    await tester.tap(find.byType(BackButton));
    await settle(tester);
    await openTab(tester, 'Ernährung');
    expect(find.byType(GoalBar), findsNWidgets(5));
    expect(find.text('0 ml / 2.000 ml'), findsOneWidget);

    // Ein einzelnes Ziel wieder entfernen.
    await tester.tap(find.byTooltip('Einstellungen'));
    await settle(tester);
    final editAgain = find.text('Ziele bearbeiten');
    await revealIn(tester, editAgain, list: find.byType(ListView));
    await tester.tap(editAgain);
    await settle(tester);

    final protein = topField('Protein (g)');
    expect(tester.widget<TextField>(protein).controller!.text, '120');
    await tester.tap(
      find.descendant(of: protein, matching: find.byTooltip('Ziel entfernen')),
    );
    await settle(tester);
    expect(tester.widget<TextField>(protein).controller!.text, isEmpty);

    final saveAgain = find.text('Speichern');
    await revealIn(tester, saveAgain, list: find.byType(ListView));
    await tester.tap(saveAgain);
    await waitUntil(tester, () => controller.settings.goals.proteinG == null);
    await waitForClosed(tester, GoalsScreen);

    expect(controller.settings.goals.waterMl, 2000);
    expect(controller.settings.goals.energyKcal, 2100);
    expect(controller.settings.goals.carbohydratesG, 250);
    expect(controller.settings.goals.fatG, 70);
  });

  testWidgets(
      'Eigenes Lebensmittel mit Mikronährstoffen anlegen, bearbeiten und löschen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);

    await openTab(tester, 'Ernährung');
    await tester.tap(find.text('Eintrag hinzufügen'));
    await settle(tester);
    await tester.tap(find.byTooltip('Eigenes Lebensmittel anlegen'));
    await settle(tester);
    expect(find.byType(FoodEditorScreen), findsOneWidget);
    final list = find.byType(ListView);

    // Ohne Namen wird nicht gespeichert. Die Meldung steht am Namensfeld
    // oben; gespeichert wird am Ende der Liste.
    final save = find.text('Speichern');
    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await settle(tester);
    expect(controller.app.nutrition.customFoods(), isEmpty);
    final nameField = topField('Name');
    await revealIn(tester, nameField, list: list, step: const Offset(0, 240));
    expect(find.text('Bitte einen Namen eingeben.'), findsOneWidget);
    await tester.enterText(nameField, 'Müsli');

    // Ohne Bezugsgröße wird nicht gespeichert.
    final chip100g = find.widgetWithText(FilterChip, '100 g');
    await revealIn(tester, chip100g, list: list);
    await tester.tap(chip100g);
    await settle(tester);
    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await settle(tester);
    expect(controller.app.nutrition.customFoods(), isEmpty);
    final basisError = find.text('Wählen Sie mindestens eine Bezugsgröße aus.');
    await revealIn(tester, basisError, list: list);
    expect(basisError, findsOneWidget);

    // Bezugsgrößen 100 g und Portion einschalten.
    await revealIn(tester, chip100g, list: list);
    await tester.tap(chip100g);
    await settle(tester);
    final chipPortion = find.widgetWithText(FilterChip, 'Portion');
    await revealIn(tester, chipPortion, list: list);
    await tester.tap(chipPortion);
    await settle(tester);

    final favorite = find.widgetWithText(SwitchListTile, 'Favorit');
    await revealIn(tester, favorite, list: list);
    await tester.tap(favorite);
    await settle(tester);

    final portionGrams = topField('Portionsgröße (g)');
    await revealIn(tester, portionGrams, list: list);
    await tester.enterText(portionGrams, '60');
    final portionLabel = topField('Bezeichnung der Portion');
    await revealIn(tester, portionLabel, list: list);
    await tester.enterText(portionLabel, 'Schale');

    final brand = topField('Marke');
    await revealIn(tester, brand, list: list);
    await tester.enterText(brand, 'Testmühle');
    await tester.enterText(topField('Barcode'), '12345678');

    await setNutrient(tester, 'Kalorien', '410');
    await setNutrient(tester, 'Protein', '12,5');
    await setNutrient(tester, 'Eisen', '4,5');
    await setNutrient(tester, 'Vitamin C', '30');
    await setNutrient(tester, 'Magnesium', '120');

    await revealIn(tester, save, list: list);
    await tester.tap(save);
    await waitUntil(
      tester,
      () => controller.app.nutrition.customFoods().length == 1,
    );
    await waitForClosed(tester, FoodEditorScreen);
    await dismissSnackBar(tester);

    final food = controller.app.nutrition.customFoods().single;
    expect(food.name, 'Müsli');
    expect(food.brand, 'Testmühle');
    expect(food.barcode, '12345678');
    expect(food.isFavorite, isTrue);
    expect(food.portionGrams, 60);
    expect(food.portionLabel, 'Schale');
    expect(food.per100g, hasLength(5));
    expect(food.per100g![Nutrient.energyKcal], 410);
    expect(food.per100g![Nutrient.protein], 12.5);
    expect(food.per100g![Nutrient.iron], 4.5);
    expect(food.per100g![Nutrient.vitaminC], 30);
    expect(food.per100g![Nutrient.magnesium], 120);
    expect(food.per100ml, isNull);
    expect(food.perPortion, isNull);

    // Die Suche zeigt das neue Lebensmittel sofort: einmal als Favorit und
    // einmal unter den eigenen Lebensmitteln.
    expect(find.text('Müsli'), findsNWidgets(2));

    await tester.tap(find.byTooltip('Details anzeigen').first);
    await settle(tester);
    expect(find.byType(FoodDetailScreen), findsOneWidget);
    expect(find.textContaining('Testmühle'), findsOneWidget);

    // Bearbeiten: Eisen ändern, Marke ersetzen.
    final editButton = find.text('Lebensmittel bearbeiten');
    await revealIn(tester, editButton, list: find.byType(ListView));
    await tester.tap(editButton);
    await settle(tester);
    expect(find.byType(FoodEditorScreen), findsOneWidget);
    expect(tester.widget<TextField>(topField('Name')).controller!.text, 'Müsli');

    final iron = nutrientField('Eisen');
    await revealIn(tester, iron, list: find.byType(ListView));
    expect(tester.widget<TextField>(iron).controller!.text, '4.5');
    await tester.enterText(iron, '6');

    final brandAgain = topField('Marke');
    await revealIn(tester, brandAgain, list: find.byType(ListView));
    await tester.enterText(brandAgain, 'Neue Mühle');

    final saveEdit = find.text('Speichern');
    await revealIn(tester, saveEdit, list: find.byType(ListView));
    await tester.tap(saveEdit);
    await waitUntil(
      tester,
      () => controller.app.nutrition.customFoods().single.brand == 'Neue Mühle',
    );
    await waitForClosed(tester, FoodEditorScreen);
    await dismissSnackBar(tester);

    final foods = controller.app.nutrition.customFoods();
    expect(foods, hasLength(1));
    final updated = foods.single;
    expect(updated.id, food.id);
    expect(updated.name, 'Müsli');
    expect(updated.per100g, hasLength(5));
    expect(updated.per100g![Nutrient.iron], 6);
    expect(updated.per100g![Nutrient.energyKcal], 410);
    expect(updated.per100g![Nutrient.protein], 12.5);
    expect(updated.portionGrams, 60);
    expect(updated.isFavorite, isTrue);

    // Die Detailansicht hat den neuen Stand übernommen.
    expect(find.byType(FoodDetailScreen), findsOneWidget);
    expect(find.textContaining('Neue Mühle'), findsOneWidget);

    // Löschen über die Detailansicht.
    final deleteButton = find.text('Löschen');
    await revealIn(tester, deleteButton, list: find.byType(ListView));
    await tester.tap(deleteButton);
    await settle(tester);
    expect(find.text('Lebensmittel löschen?'), findsOneWidget);
    await tester.tap(find.text('Löschen').last);
    await waitUntil(
      tester,
      () => controller.app.nutrition.customFoods().isEmpty,
    );
    await waitForClosed(tester, FoodDetailScreen);

    expect(find.text('Müsli'), findsNothing);
  });
}
