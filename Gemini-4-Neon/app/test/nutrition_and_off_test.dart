import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/config/food_api_config.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/models/food_item.dart';
import 'package:morphhealth/core/models/hydration_entry.dart';
import 'package:morphhealth/core/models/local_date.dart';
import 'package:morphhealth/core/models/meal_entry.dart';
import 'package:morphhealth/core/models/nutrients.dart';
import 'package:morphhealth/core/services/food_api_client.dart';
import 'package:morphhealth/core/services/nutrition_service.dart';
import 'package:morphhealth/core/storage/health_repository.dart';

class _MockTransport implements FoodHttpTransport {
  _MockTransport(this.handler);

  final FoodHttpResponse Function(Uri uri, Map<String, String> headers) handler;
  final List<Uri> requestedUris = [];
  final List<Map<String, String>> requestedHeaders = [];

  @override
  Future<FoodHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    requestedUris.add(uri);
    requestedHeaders.add(headers);
    return handler(uri, headers);
  }
}

void main() {
  group('Nutrition domain & Open Food Facts integration', () {
    test('supports all 31 required nutrients (energy, 3 macros, 6 extended, 13 vitamins, 8 minerals)', () {
      expect(NutrientKey.values.length, 31);
      expect(NutrientKey.byGroup(NutrientGroup.energyAndMacros).length, 4);
      expect(NutrientKey.byGroup(NutrientGroup.extended).length, 6);
      expect(NutrientKey.byGroup(NutrientGroup.vitamins).length, 13);
      expect(NutrientKey.byGroup(NutrientGroup.minerals).length, 8);
    });

    test('computes g, ml, serving conversions, combined caffeine, and 7d/28d trends', () async {
      final tmp = await Directory.systemTemp.createTemp('mh_nut_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final clock = OffsetAwareFixedClock.parse('2026-09-23T09:00:00Z');
      final repo = await HealthRepository.open(
        dataDir: tmp.path,
        masterKey: VaultCrypto.randomBytes(32),
        clock: clock,
      );
      final service = NutritionService(repo);
      final d = LocalDate(2026, 9, 23);

      final drink = FoodItem(
        id: 'drink_1',
        name: 'Energy Mate',
        source: FoodSource.custom,
        baseUnit: BaseUnit.ml,
        servingSize: 250,
        servingUnit: BaseUnit.ml,
        nutrientsPer100: NutrientProfile({
          NutrientKey.caloriesKcal: 40,
          NutrientKey.carbsG: 10,
          NutrientKey.caffeineMg: 32,
          NutrientKey.vitaminB3Mg: 8,
          NutrientKey.vitaminB12Ug: 0.5,
          NutrientKey.ironMg: 1.2,
        }),
        createdAt: '2026-09-23T08:00:00Z',
        updatedAt: '2026-09-23T08:00:00Z',
      );

      // 1 serving = 250 ml => 2.5x per 100 ml
      final meal1 = MealEntry.fromFood(
        id: 'm1',
        food: drink,
        amount: 1,
        unit: AmountUnit.serving,
        mealType: MealType.snack,
        localDate: d,
        timestamp: '2026-09-23T09:00:00Z',
      );
      // 100 ml direct
      final meal2 = MealEntry.fromFood(
        id: 'm2',
        food: drink,
        amount: 100,
        unit: AmountUnit.ml,
        mealType: MealType.lunch,
        localDate: d,
        timestamp: '2026-09-23T12:00:00Z',
      );
      await repo.upsertMeal(meal1);
      await repo.upsertMeal(meal2);
      await repo.upsertWater(
        WaterEntry(
          id: 'w1',
          amountMl: 500,
          localDate: d,
          timestamp: '2026-09-23T10:00:00Z',
        ),
      );
      await repo.upsertCaffeine(
        CaffeineEntry(
          id: 'c1',
          amountMg: 60,
          localDate: d,
          timestamp: '2026-09-23T08:30:00Z',
          label: 'Espresso',
        ),
      );

      final day = service.summarizeDay(d);
      expect(day.totals.caloriesKcal, closeTo(140.0, 0.01));
      expect(day.totals.carbsG, closeTo(35.0, 0.01));
      expect(day.caffeineFromFoodMg, closeTo(112.0, 0.01));
      expect(day.caffeineAddedMg, closeTo(60.0, 0.01));
      expect(day.totalCaffeineMg, closeTo(172.0, 0.01));
      expect(day.totals.get(NutrientKey.vitaminB3Mg), closeTo(28.0, 0.01));
      expect(day.totals.get(NutrientKey.vitaminB12Ug), closeTo(1.75, 0.01));
      expect(day.totals.get(NutrientKey.ironMg), closeTo(4.2, 0.01));
      expect(day.waterMl, 500);

      // Re-log meal1
      final relogged = service.buildRelogEntry(
        meal1,
        targetDate: d.addDays(1),
        timestamp: '2026-09-24T09:00:00Z',
      );
      expect(relogged.id, isNot(equals(meal1.id)));
      expect(relogged.localDate, d.addDays(1));
      expect(relogged.computedNutrients.caloriesKcal, closeTo(100.0, 0.01));

      // 7-day & 28-day trends
      final trend7 = service.buildTrend(
        endDate: d,
        days: 7,
        nutrient: NutrientKey.ironMg,
      );
      expect(trend7.points.length, 7);
      expect(trend7.points.last.value, closeTo(4.2, 0.01));

      final water28 = service.buildTrend(endDate: d, days: 28, isWater: true);
      expect(water28.points.length, 28);
      expect(water28.points.last.value, 500.0);
    });

    test('parses OFF v3.6 nutrition.aggregated_set & search.pl nutriments with exact unit conversions', () async {
      final transport = _MockTransport((uri, headers) {
        if (uri.path == '/api/v3.6/product/4000123456789.json') {
          return FoodHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'status': 'success',
              'product': {
                'code': '4000123456789',
                'product_name_de': 'Multivitamin Haferdrink',
                'product_name_en': 'Multivitamin Oat Drink',
                'brands': 'TestMarke',
                'serving_size': '250 ml',
                'serving_quantity': 250,
                'serving_quantity_unit': 'ml',
                'nutrition': {
                  'aggregated_set': {
                    'per': '100ml',
                    'nutrients': {
                      'energy-kcal': {'value': 48, 'unit': 'kcal'},
                      'proteins': {'value': 1.2, 'unit': 'g'},
                      'carbohydrates': {'value': 7.5, 'unit': 'g'},
                      'fat': {'value': 1.4, 'unit': 'g'},
                      'saturated-fat': {'value': 0.2, 'unit': 'g'},
                      'sugars': {'value': 4.1, 'unit': 'g'},
                      'fiber': {'value': 0.8, 'unit': 'g'},
                      'salt': {'value': 0.1, 'unit': 'g'},
                      'sodium': {'value': 0.04, 'unit': 'g'},
                      'caffeine': {'value': 0.032, 'unit': 'g'},
                      'vitamin-a': {'value': 0.00012, 'unit': 'g'}, // 120 µg
                      'vitamin-c': {'value': 12, 'unit': 'mg'},
                      'vitamin-d': {'value': 7.5e-7, 'unit': 'g'}, // 0.75 µg
                      'vitamin-e': {'value': 0.0018, 'unit': 'g'}, // 1.8 mg
                      'phylloquinone': {'value': 1.1e-5, 'unit': 'g'}, // 11 µg
                      'vitamin-b1': {'value': 0.0002, 'unit': 'g'}, // 0.2 mg
                      'vitamin-b2': {'value': 0.00021, 'unit': 'g'}, // 0.21 mg
                      'vitamin-pp': {'value': 0.0024, 'unit': 'g'}, // 2.4 mg B3
                      'pantothenic-acid': {'value': 0.0009, 'unit': 'g'}, // 0.9 mg B5
                      'vitamin-b6': {'value': 0.00021, 'unit': 'g'}, // 0.21 mg
                      'biotin': {'value': 7.5e-6, 'unit': 'g'}, // 7.5 µg B7
                      'vitamin-b9': {'value': 3e-5, 'unit': 'g'}, // 30 µg B9
                      'vitamin-b12': {'value': 3.8e-7, 'unit': 'g'}, // 0.38 µg
                      'calcium': {'value': 0.12, 'unit': 'g'}, // 120 mg
                      'iron': {'value': 0.0021, 'unit': 'g'}, // 2.1 mg
                      'magnesium': {'value': 0.056, 'unit': 'g'}, // 56 mg
                      'potassium': {'value': 0.3, 'unit': 'g'}, // 300 mg
                      'zinc': {'value': 0.0015, 'unit': 'g'}, // 1.5 mg
                      'selenium': {'value': 8.25e-6, 'unit': 'g'}, // 8.25 µg
                      'iodine': {'value': 2.25e-5, 'unit': 'g'}, // 22.5 µg
                      'phosphorus': {'value': 0.105, 'unit': 'g'}, // 105 mg
                    },
                  },
                },
              },
            }),
          );
        }
        if (uri.path == '/api/v3.6/product/00000000.json') {
          return FoodHttpResponse(statusCode: 404, body: '{"status":"failure"}');
        }
        if (uri.path == '/cgi/search.pl') {
          return FoodHttpResponse(
            statusCode: 200,
            body: jsonEncode({
              'count': 1,
              'page': 1,
              'page_size': 20,
              'products': [
                {
                  'code': '12345678',
                  'product_name': 'Fallback KJ Product',
                  'nutriments': {
                    'energy-kj_100g': 418.4,
                    'proteins_100g': 5.0,
                    'iron_100g': 0.0035,
                    'vitamin-b12_100g': 1e-6,
                  },
                },
              ],
            }),
          );
        }
        return FoodHttpResponse(statusCode: 500, body: 'unexpected');
      });

      final client = OpenFoodFactsClient(
        config: const FoodApiConfig(
          baseUrl: 'https://mirror.example.org',
          userAgent: 'MorphHealth-Test/1.0',
        ),
        transport: transport,
      );

      final lookup = await client.lookupBarcode('4000123456789');
      expect(lookup.found, isTrue);
      expect(transport.requestedHeaders.first['User-Agent'], 'MorphHealth-Test/1.0');
      expect(transport.requestedUris.first.host, 'mirror.example.org');

      final p = lookup.product!;
      expect(p.baseUnit, BaseUnit.ml);
      expect(p.servingSize, 250);
      expect(p.nutrientsPer100.values.length, 31);
      expect(p.nutrientsPer100.get(NutrientKey.sodiumMg), closeTo(40.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.caffeineMg), closeTo(32.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminAUg), closeTo(120.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminCMg), closeTo(12.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminDUg), closeTo(0.75, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminKUg), closeTo(11.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminB3Mg), closeTo(2.4, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminB5Mg), closeTo(0.9, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminB7Ug), closeTo(7.5, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminB9Ug), closeTo(30.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.vitaminB12Ug), closeTo(0.38, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.calciumMg), closeTo(120.0, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.ironMg), closeTo(2.1, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.seleniumUg), closeTo(8.25, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.iodineUg), closeTo(22.5, 0.01));
      expect(p.nutrientsPer100.get(NutrientKey.phosphorusMg), closeTo(105.0, 0.01));

      final missing = await client.lookupBarcode('00000000');
      expect(missing.found, isFalse);

      final searchRes = await client.search('kj test', page: 1);
      expect(searchRes.products.length, 1);
      final sp = searchRes.products.first;
      expect(sp.nutrientsPer100.caloriesKcal, closeTo(100.0, 0.1));
      expect(sp.nutrientsPer100.get(NutrientKey.ironMg), closeTo(3.5, 0.01));
      expect(sp.nutrientsPer100.get(NutrientKey.vitaminB12Ug), closeTo(1.0, 0.01));
    });
  });
}
