import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/cycle.dart';
import 'package:morphhealth/core/food_api.dart';
import 'package:morphhealth/core/i18n.dart';
import 'package:morphhealth/core/model.dart';
import 'package:morphhealth/core/nutrients.dart';
import 'package:morphhealth/core/repository.dart';
import 'package:morphhealth/core/store.dart';

void main() {
  test('nutrient keys cover the required vitamins and minerals', () {
    expect(nutrientKeys.length, 31);
    for (final key in [
      'vitamin_a_ug', 'vitamin_c_mg', 'vitamin_d_ug', 'vitamin_e_mg',
      'vitamin_k_ug', 'vitamin_b1_mg', 'vitamin_b2_mg', 'vitamin_b3_mg',
      'vitamin_b5_mg', 'vitamin_b6_mg', 'vitamin_b7_ug', 'vitamin_b9_ug',
      'vitamin_b12_ug', 'calcium_mg', 'iron_mg', 'magnesium_mg',
      'potassium_mg', 'zinc_mg', 'selenium_ug', 'iodine_ug', 'phosphorus_mg',
    ]) {
      expect(nutrientKeys, contains(key));
    }
    final scaled = scaleNutrients({'kcal': 100.0}, 1.5);
    expect(scaled['kcal'], 150);
    expect(scaled['protein_g'], 0);
  });

  test('day summary adds macros, micros, water and caffeine', () async {
    final dir = await Directory.systemTemp.createTemp('mh_test_');
    final store = DataStore(
      dataDir: Directory('${dir.path}/data'),
      keyFile: File('${dir.path}/key.bin'),
    );
    final repo = HealthRepository(store);
    await repo.load();
    final food = await repo.addFood(FoodItem(
      id: 'f1',
      name: 'Test',
      per100g: {'kcal': 200.0, 'protein_g': 10.0, 'potassium_mg': 300.0},
    ));
    await repo.addConsumption(ConsumptionEntry(
      id: 'c1',
      foodId: food.id,
      amount: 150,
      unit: 'g',
      at: '2026-09-23T08:00:00+02:00',
    ));
    await repo.addWater(WaterEntry(
        id: 'w1', amountMl: 250, at: '2026-09-23T09:00:00+02:00'));
    await repo.addCaffeine(CaffeineEntry(
        id: 'ca1', amountMg: 80, at: '2026-09-23T09:00:00+02:00'));
    final summary = repo.daySummary('2026-09-23');
    expect(summary.totals['kcal'], 300);
    expect(summary.totals['protein_g'], 15);
    expect(summary.totals['potassium_mg'], 450);
    expect(summary.waterMl, 250);
    expect(summary.caffeineMg, 80);
    expect(repo.daySummary('2026-09-22').totals['kcal'], 0);
    await dir.delete(recursive: true);
  });

  test('cycle forecast learns from recorded history', () {
    final periods = [
      PeriodEntry(id: '1', start: '2026-07-18', end: '2026-07-22'),
      PeriodEntry(id: '2', start: '2026-08-15', end: '2026-08-19'),
      PeriodEntry(id: '3', start: '2026-09-12', end: '2026-09-16'),
    ];
    final assessment = assessCycle(periods, '2026-09-20');
    expect(assessment.recordedCycles, 2);
    expect(assessment.averageCycleDays, closeTo(28, 0.01));
    expect(assessment.predictedStart, '2026-10-10');
    expect(assessment.dayOfCycle, 9);
    expect(assessment.explanationDe, contains('28.0'));
    final noData = assessCycle([], '2026-09-20');
    expect(noData.confidence, 'none');
    expect(noData.predictedStart, isNull);
  });

  test('encrypted store and portable round trip', () async {
    final dir = await Directory.systemTemp.createTemp('mh_round_');
    final store = DataStore(
      dataDir: Directory('${dir.path}/data'),
      keyFile: File('${dir.path}/key.bin'),
    );
    final repo = HealthRepository(store);
    await repo.load();
    await repo.addWeight(WeightEntry(
        id: 'w1', date: '2026-09-23', kg: 72.5, note: 'morgen'));
    final exported = repo.exportDocument();
    expect(jsonEncode(exported), contains('morgen'));
    await repo.wipe();
    expect(repo.data.weights, isEmpty);
    await repo.importDocument(exported);
    expect(repo.data.weights.single.kg, 72.5);
    final raw = await store.dataFile.readAsString();
    expect(raw, isNot(contains('morgen')));
    expect(jsonDecode(raw)['cipher'], 'aes-256-gcm');
    final backup = await BackupCodec.createBackup(repo.data, 'geheim123');
    expect(backup, isNot(contains('morgen')));
    final restored = await BackupCodec.readBackup(backup, 'geheim123');
    expect(restored.weights.single.kg, 72.5);
    await dir.delete(recursive: true);
  });

  test('Open Food Facts nutrient projection converts units', () {
    final values = parseOffNutriments({
      'energy-kcal_100g': 89,
      'proteins_100g': 1.1,
      'sodium_100g': 0.012,
      'calcium_100g': 0.12,
      'vitamin-b12_100g': 3.8e-7,
      'vitamin-c_100g': 0.0087,
      'calcium_unit': 'g',
      'sodium_unit': 'g',
      'vitamin-b12_unit': 'g',
      'vitamin-c_unit': 'g',
    });
    expect(values['kcal'], 89);
    expect(values['sodium_mg'], closeTo(12, 0.001));
    expect(values['calcium_mg'], closeTo(120, 0.001));
    expect(values['vitamin_b12_ug'], closeTo(0.38, 0.001));
    expect(values['vitamin_c_mg'], closeTo(8.7, 0.001));
  });

  test('localization covers both languages', () {
    expect(L10n('de').t('navNutrition'), 'Ernährung');
    expect(L10n('en').t('navNutrition'), 'Nutrition');
    expect(L10n('de').nutrient('vitamin_b12_ug'), 'Vitamin B12');
    expect(L10n('en').nutrient('vitamin_b12_ug'), 'Vitamin B12');
    final missing = deStrings.keys.where((key) => !enStrings.containsKey(key));
    expect(missing, isEmpty);
  });
}
