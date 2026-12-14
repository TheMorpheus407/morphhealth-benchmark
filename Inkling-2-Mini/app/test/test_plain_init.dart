import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

import 'package:morphhealth/core/app_config.dart';
import 'package:morphhealth/core/app_store.dart';
import 'package:morphhealth/shared/models.dart';
import 'package:morphhealth/shared/nutrition.dart';

void main() {
  test('store inits and persists encrypted round-trip', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = Directory.systemTemp.createTempSync('mh-widget-test-');
    final store = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store.init();
    expect(store.initialized, isTrue);
    expect(store.initError, isNull);

    await store.setWeightUnit('lb');
    expect(store.data.settings.weightUnit, 'lb');

    final file = File('${dir.path}/morphhealth.db');
    expect(await file.exists(), isTrue);

    final store2 = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store2.init();
    expect(store2.data.settings.weightUnit, 'lb');
  });

  test('nutrition entries persist through round-trip', () async {
    final dir = Directory.systemTemp.createTempSync('mh-widget-test-');
    final store = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store.init();

    final entry = NutritionEntry(
      id: 'e1', foodId: 'custom:c1', foodName: 'Apfel',
      unit: QuantityUnit.grams, quantity: 150,
      meal: Meal.snack,
      when: LocalDateTime('2026-09-23', '12:00'),
      per100g: NutrientValues({'energyKcal': 52}),
    );
    await store.setNutritionEntry(entry);

    final store2 = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store2.init();
    expect(store2.data.nutritionEntries.length, 1);
    expect(store2.data.nutritionEntries.first.foodName, 'Apfel');
    expect(store2.data.nutritionEntries.first.per100g['energyKcal'], closeTo(52, 0.001));
  });

  test('custom food round-trip', () async {
    final dir = Directory.systemTemp.createTempSync('mh-widget-test-');
    final store = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store.init();

    final food = CustomFood(
      id: 'f1', name: 'Mein Essen',
      portionSize: 200, portionUnit: 'g',
      per100g: NutrientValues({'energyKcal': 150}),
    );
    await store.setCustomFood(food);

    final store2 = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store2.init();
    expect(store2.data.customFoods.length, 1);
    expect(store2.data.customFoods.first.name, 'Mein Essen');
  });

  test('delete-all clears data', () async {
    final dir = Directory.systemTemp.createTempSync('mh-widget-test-');
    final store = AppStore(config: AppConfig.fromEnvironment(), testDataDir: dir);
    await store.init();
    await store.setWeightUnit('lb');
    expect(store.data.settings.weightUnit, 'lb');

    await store.deleteAllData();
    expect(store.data.settings.weightUnit, 'kg');
    expect(store.data.nutritionEntries.isEmpty, isTrue);
  });
}
