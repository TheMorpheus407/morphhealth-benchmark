import 'dart:async';
import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/shared/models.dart';
import 'package:morphhealth/shared/nutrition.dart';
import 'package:morphhealth/shared/day.dart';
import 'package:morphhealth/shared/cycle.dart';
import 'package:morphhealth/shared/storage.dart';
import 'package:morphhealth/shared/data_service.dart';

void main() {
  test('entry scaling (g/ml/portion)', () {
    final f = CustomFood(
      id: 'c1',
      name: 'Haferbrei',
      portionSize: 100,
      portionUnit: 'g',
      per100g: NutrientValues({
        'energyKcal': 150,
        'protein': 12,
        'carbs': 30,
        'fat': 3,
      }),
    );
    final entry = NutritionEntry(
      id: 'e1', foodId: 'custom:c1', foodName: f.name, unit: QuantityUnit.grams,
      quantity: 200, meal: Meal.breakfast, when: LocalDateTime('2026-09-23', '07:30'),
      per100g: f.per100g, portionSize: f.portionSize, portionUnit: f.portionUnit,
    );
    expect(entry.scaledValues()['energyKcal']!, closeTo(300.0, 0.001));
    expect(entry.scaledValues()['protein']!, closeTo(24.0, 0.001));

    final portion = NutritionEntry(
      id: 'e2', foodId: 'custom:c1', foodName: f.name, unit: QuantityUnit.portions,
      quantity: 2, meal: Meal.lunch, when: LocalDateTime('2026-09-23', '12:00'),
      per100g: f.per100g, portionSize: 100, portionUnit: 'g',
    );
    expect(portion.scaledValues()['energyKcal']!, closeTo(300.0, 0.001));
    expect(portion.scaledValues()['protein']!, closeTo(24.0, 0.001));

    // Portion ohne bekannte Portionsgröße -> leere Werte (Warnung)
    final noServing = NutritionEntry(
      id: 'e3', foodId: 'x', foodName: 'Unbekannt', unit: QuantityUnit.portions,
      quantity: 1, meal: Meal.snack, when: LocalDateTime('2026-09-23'),
      per100g: f.per100g, portionSize: null,
    );
    expect(noServing.scaledValues().values.values.every((v) => v == null), isTrue);
  });

  test('nutrition day totals and water progress', () {
    final data = HealthData(
      nutritionEntries: [
        NutritionEntry(id: 'e1', foodId: 'x', foodName: 'Apfel', unit: QuantityUnit.grams,
            quantity: 100, meal: Meal.snack, when: LocalDateTime('2026-09-23', '12:00'),
            per100g: NutrientValues({'energyKcal': 52, 'caffeine': 0.0001})),
        NutritionEntry(id: 'e2', foodId: 'x', foodName: 'Kaffee', unit: QuantityUnit.milliliters,
            quantity: 250, meal: Meal.breakfast, when: LocalDateTime('2026-09-23', '08:00'),
            per100g: NutrientValues({'energyKcal': 2, 'caffeine': 0.01})),
      ],
      waterLogs: [WaterLog(id: 'w1', date: '2026-09-23', ml: 300), WaterLog(id: 'w2', date: '2026-09-23', ml: 500)],
      caffeineLogs: [CaffeineLog(id: 'c1', date: '2026-09-23', mg: 75)],
    );
    data.settings.targets.waterMl = 1000;
    final day = nutritionDay(data, '2026-09-23', null);
    expect(day.waterMl, 800);
    expect(day.waterProgress, closeTo(0.8, 0.001));
    expect(day.totals['energyKcal']!, closeTo(52 + 5, 0.001)); // 52 (Apfel) + 250/100*2 (Kaffee)
    expect(day.foodCaffeineMg, closeTo(25.1, 0.5)); // 250/100*0.01g + 0.0001g
    expect(day.loggedCaffeineMg, 75);
    expect(day.entries.length, 2);
    expect(day.entries.first.foodName, 'Kaffee'); // sortiert nach Uhrzeit
  });

  test('cycle forecast and explanation', () {
    final records = <PeriodRecord>[
      PeriodRecord(id: 'p1', start: '2026-06-01', end: '2026-06-06', intensity: FlowIntensity.medium),
      PeriodRecord(id: 'p2', start: '2026-06-29', end: '2026-07-04', intensity: FlowIntensity.medium),
      PeriodRecord(id: 'p3', start: '2026-07-28', end: '2026-08-02', intensity: FlowIntensity.medium),
    ];
    final today = '2026-08-20';
    final forecast = forecastCycle(records, today, 'de', true);
    expect(forecast.status, 'ok');
    expect(forecast.avgCycleLengthDays, 29);
    expect(forecast.nextStart, '2026-08-26');
    expect(forecast.sampleCycles, 2);
    expect(forecast.daysUntilNext, 6);
    expect(forecast.explanation.isNotEmpty, isTrue);

    final tooLittle = forecastCycle([
      PeriodRecord(id: 'p1', start: '2026-06-01', end: '2026-06-06', intensity: FlowIntensity.light),
    ], '2026-08-20', 'de', true);
    expect(tooLittle.status, 'too-little-data');

    final diary = forecastCycle(records, today, 'de', false);
    expect(diary.status, 'settings-disabled');

    // Englisch: gleiche Logik, andere Erklärung
    final en = forecastCycle(records, today, 'en', true);
    expect(en.status, 'ok');
    expect(en.explanation.toLowerCase(), contains('history'));
  });

  test('encrypted store roundtrip', () async {
    final tmp = await Directory.systemTemp.createTemp('mh-test-');
    addTearDown(() => tmp.delete(recursive: true));
    final store = EncryptedFileStore(tmp);
    final key = List<int>.generate(32, (i) => i % 256);
    final data = HealthData(
      nutritionEntries: [
        NutritionEntry(id: 'e1', foodId: 'custom:c1', foodName: 'Test', unit: QuantityUnit.grams,
            quantity: 100, meal: Meal.breakfast, when: LocalDateTime('2026-09-20', '07:00'),
            per100g: NutrientValues({'energyKcal': 123.4})),
      ],
    );
    await store.write(key, DataDocument(exportedAt: '2026-09-23T00:00:00Z', data: data).toJson());
    final loaded = await store.read(key);
    expect(loaded, isNotNull);
    final doc = DataDocument.fromJson(loaded!);
    expect(doc.data.nutritionEntries.single.foodName, 'Test');
    expect(doc.data.nutritionEntries.single.per100g['energyKcal'], closeTo(123.4, 0.001));

    final badKey = List<int>.filled(32, 1);
    await expectLater(store.read(badKey), throwsFormatException);
  });

  test('backup roundtrip with passphrase', () async {
    final plaintext = utf8.encode(jsonEncode({
      'format': 'morphhealth-data',
      'version': 1,
      'exportedAt': 'x',
      'data': HealthData().toJson(),
    }));
    final backup = await BackupCrypto.create(passphrase: 'geheim!', plaintext: plaintext);
    final restored = await BackupCrypto.restore(passphrase: 'geheim!', bytes: backup);
    expect(utf8.decode(restored), utf8.decode(plaintext));
    await expectLater(
        BackupCrypto.restore(passphrase: 'falsch', bytes: backup), throwsFormatException);
  });

  test('export/import plaintext', () async {
    final data = HealthData(
      nutritionEntries: [
        NutritionEntry(id: 'e1', foodId: 'custom:c1', foodName: 'Apfel', unit: QuantityUnit.grams,
            quantity: 150, meal: Meal.snack, when: LocalDateTime('2026-09-22'),
            per100g: NutrientValues({'energyKcal': 52})),
      ],
      weightEntries: [WeightEntry(id: 'w1', date: '2026-09-22', kg: 80.5)],
    );
    final service = DataService(EncryptedFileStore(Directory.systemTemp.createTempSync('mh-test-')));
    final text = service.exportPlaintext(data);
    final imported = service.import(text);
    expect(imported.nutritionEntries.single.foodName, 'Apfel');
    expect(imported.weightEntries.single.kg, closeTo(80.5, 0.001));

    expect(() => service.import('{"format":"falsch","version":1,"data":{}}'), throwsFormatException);
  });

  test('export validation', () async {
    final service = DataService(EncryptedFileStore(Directory.systemTemp.createTempSync('mh-test-')));
    // Kompatible Version, aber fehlende data
    expect(() => service.import('{"format":"morphhealth-data","version":1}'), throwsFormatException);
  });
}

