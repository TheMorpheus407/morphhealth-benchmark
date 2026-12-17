import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/state/app_controller.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import 'support/test_harness.dart';

Future<FoodItem> seedFood(AppController controller) {
  return controller.app.nutrition.saveCustomFood(
    name: 'Haferflocken',
    brand: 'Testmühle',
    per100g: <Nutrient, double>{
      Nutrient.energyKcal: 370,
      Nutrient.protein: 13.5,
      Nutrient.carbohydrates: 58.7,
      Nutrient.fat: 7,
      Nutrient.fiber: 10,
    },
  );
}

void main() {
  testWidgets('Verzehreintrag zeigt Nährwerte und lässt sich ändern',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    late FoodItem food;
    await runAsync(tester, () async {
      food = await seedFood(controller);
      await controller.app.nutrition.addEntry(
        food: food,
        quantity: 50,
        unit: QuantityUnit.g,
        meal: MealType.breakfast,
        date: today,
        time: '08:00',
      );
    });

    await openTab(tester, 'Ernährung');
    expect(find.text('1 Eintrag'), findsWidgets);
    await scrollTo(tester, find.textContaining('Haferflocken'));
    expect(find.textContaining('Haferflocken'), findsWidgets);

    await tester.tap(find.textContaining('Haferflocken').first);
    await settle(tester);
    expect(find.text('Eintrag bearbeiten'), findsOneWidget);

    final quantity = fieldWithLabel('Menge');
    expect(quantity, findsOneWidget);
    await scrollTo(tester, quantity);
    await tester.enterText(quantity, '100');
    await scrollTo(tester, find.text('Speichern'));
    await tester.tap(find.text('Speichern'));
    await settle(tester);

    final entry = controller.app.nutrition.entriesOn(today).single;
    expect(entry.quantity, 100);
    expect(entry.nutrients[Nutrient.energyKcal], closeTo(370, 0.01));
    expect(entry.nutrients[Nutrient.protein], closeTo(13.5, 0.01));
    expect(controller.app.nutrition.day(today).totals[Nutrient.energyKcal],
        closeTo(370, 0.01));
  });

  testWidgets('Lebensmittelsuche arbeitet ohne Online-Zugriff lokal',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    await runAsync(tester, () async {
      await controller.updateSettings(
        (s) => s.copyWith(onlineSearchEnabled: false),
      );
      await seedFood(controller);
    });

    await openTab(tester, 'Ernährung');
    await tester.tap(find.text('Eintrag hinzufügen'));
    await settle(tester);

    expect(find.text('Lebensmittel suchen'), findsOneWidget);
    expect(find.text('Die Online-Suche ist deaktiviert.'), findsOneWidget);
    expect(find.text('Eigene Lebensmittel'), findsOneWidget);
    expect(find.text('Haferflocken'), findsWidgets);

    await tester.enterText(fieldWithLabel('Name oder Marke'), 'Hafer');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    expect(find.text('Lokale Lebensmittel'), findsOneWidget);
    expect(find.text('Haferflocken'), findsWidgets);

    await tester.tap(find.text('Barcode'));
    await settle(tester);
    await tester.enterText(fieldWithLabel('Barcode-Nummer eingeben'), 'abc');
    await tester.tap(find.text('Produkt abrufen'));
    await settle(tester);
    expect(find.text('Bitte 4 bis 18 Ziffern eingeben.'), findsOneWidget);
  });

  testWidgets('Eintrag lässt sich über die Historie für heute wiederholen',
      (tester) async {
    usePhoneViewport(tester);
    final platform = FakePlatformApi(dataDir: createTempDataDir().path);
    final controller = await startApp(tester, platform);
    final today = controller.today;
    final yesterday = today.addDays(-1);
    late FoodItem food;
    await runAsync(tester, () async {
      food = await seedFood(controller);
      await controller.app.nutrition.addEntry(
        food: food,
        quantity: 40,
        unit: QuantityUnit.g,
        meal: MealType.dinner,
        date: yesterday,
      );
    });

    await tester.tap(find.byTooltip('Historie'));
    await settle(tester);
    expect(find.text('Historie'), findsOneWidget);
    expect(find.textContaining('Haferflocken'), findsWidgets);

    await tester.tap(find.byTooltip('Menü'));
    await settle(tester);
    await tester.tap(find.text('Erneut erfassen').last);
    await settle(tester);
    expect(find.text('Eintrag erneut erfassen'), findsOneWidget);
    await tester.tap(find.text('Erneut erfassen').last);
    await settle(tester);

    final repeated = controller.app.nutrition.entriesOn(today);
    expect(repeated, hasLength(1));
    expect(repeated.single.quantity, 40);
    expect(repeated.single.meal, MealType.dinner);
    expect(controller.app.nutrition.entriesOn(yesterday), hasLength(1));
  });
}
