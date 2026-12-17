import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/domain.dart';
import 'package:morphhealth/core/food.dart';

void main() {
  test('portable example survives JSON and supplies all diary areas', () {
    final document = parseDocument(jsonDecode(jsonEncode(exampleDocument())));
    expect(document, equals(exampleDocument()));
    expect(rowsOf(document, 'periods'), hasLength(3));
    expect(rowsOf(document, 'symptoms'), hasLength(1));
    expect(rowsOf(document, 'weights'), hasLength(1));
  });

  test(
    'imports reject invalid dates, duplicate IDs and incompatible units',
    () {
      final document = exampleDocument();
      final rows = rowsOf(document, 'entries');
      rows.first['date'] = '2026-02-30';
      expect(() => parseDocument(document), throwsFormatException);
      rows.first['date'] = '2026-09-20';
      rows.first['unit'] = 'ml';
      expect(() => parseDocument(document), throwsFormatException);
      rows.first['unit'] = 'g';
      rows.add({...rows.first});
      expect(() => parseDocument(document), throwsFormatException);
    },
  );

  test('nutrition scales portions, volume and all supported nutrients', () {
    final document = emptyDocument();
    final food = <String, dynamic>{
      'id': 'recipe',
      'name': 'Recipe',
      'source': 'custom',
      'basis': 'g',
      'density': 1.5,
      'portionAmount': 50,
      'nutrients': <String, dynamic>{
        for (final item in nutrients) item.key: 100,
      },
    };
    rowsOf(document, 'foods').add(food);
    rowsOf(document, 'entries').addAll([
      {
        'id': 'breakfast',
        'food': food,
        'amount': 2,
        'unit': 'portion',
        'date': '2026-09-26',
        'meal': 'breakfast',
      },
      {
        'id': 'snack',
        'food': food,
        'amount': 200,
        'unit': 'ml',
        'date': '2026-09-26',
        'meal': 'snack',
      },
      {
        'id': 'other-day',
        'food': food,
        'amount': 100,
        'unit': 'g',
        'date': '2026-09-25',
        'meal': 'dinner',
      },
    ]);
    rowsOf(document, 'drinks').addAll([
      {'id': 'water', 'kind': 'water', 'amount': 250, 'date': '2026-09-26'},
      {
        'id': 'caffeine',
        'kind': 'caffeine',
        'amount': 50,
        'date': '2026-09-26',
      },
    ]);
    final day = nutritionDay(parseDocument(document), '2026-09-26');
    expect(day['waterMl'], 250);
    expect(day['loggedCaffeineMg'], 50);
    expect(day['entries'], hasLength(2));
    expect(day['totals'], {
      for (final item in nutrients)
        item.key: item.key == 'caffeine' ? 450 : 400,
    });
  });

  test(
    'forecast uses personal start dates, honors date and can be disabled',
    () {
      final document = parseDocument(exampleDocument());
      expect(
        cycleForecast(document, '2026-08-01')['status'],
        'insufficient_history',
      );
      final estimate = cycleForecast(document, '2026-09-21');
      expect(estimate['cycleDays'], 29);
      expect(estimate['start'], '2026-10-19');
      expect(estimate['earliest'], '2026-10-14');
      expect(estimate['latest'], '2026-10-24');
      expect(estimate['sampleCount'], 2);
      final earlierClock = cycleForecast(
        document,
        '2026-09-21',
        today: '2026-09-19',
      );
      expect(earlierClock['cycleDays'], 28);
      expect(earlierClock['start'], '2026-09-19');
      expect(cycleForecast(document, '2026-10-26')['overdue'], true);
      (document['settings'] as Json)['showForecast'] = false;
      expect(cycleForecast(document, '2026-09-21')['status'], 'disabled');
    },
  );

  test('period calendar includes spotting and stops open ranges at today', () {
    final document = parseDocument(exampleDocument());
    expect(
      periodsForDay(document, '2026-08-21').single['id'],
      'example-period-2',
    );
    expect(
      periodsForDay(document, '2026-09-25', today: '2026-09-25'),
      hasLength(1),
    );
    expect(periodsForDay(document, '2026-09-26', today: '2026-09-25'), isEmpty);
  });

  test(
    'OFF legacy nutrients are standardized before applying display units',
    () {
      final food = foodFromOff({
        'code': '0123456789012',
        'product_name': 'Food',
        'product_name_de': 'Lebensmittel',
        'product_quantity_unit': 'ml',
        'serving_quantity': '40',
        'serving_quantity_unit': 'g',
        'nutriments': {
          'energy_100g': 418.4,
          'calcium_100g': 0.125,
          'calcium_unit': 'mg',
          'vitamin-d_100g': 0.000005,
          'sodium_100g': 0,
        },
      })!;
      expect(food['name'], 'Lebensmittel');
      expect(food['basis'], 'g');
      expect(food['portionAmount'], 40);
      final facts = food['nutrients'] as Json;
      expect(facts['kcal'], closeTo(100, 0.000001));
      expect(facts['calcium'], 125);
      expect(facts['vitaminD'], closeTo(5, 0.000001));
      expect(facts['sodium'], 0);
      expect(facts.containsKey('protein'), false);
    },
  );

  test('OFF v3 uses package basis and respects per-nutrient units', () {
    final food = foodFromOff({
      'code': '0123456789012',
      'product_name': 'Drink',
      'product_quantity_unit': 'ml',
      'serving_size': '0.33 l',
      'nutrition': {
        'aggregated_set': {
          'preparation': 'as_sold',
          'per': '100g',
          'nutrients': {
            'energy-kcal': {'value': 40, 'unit': 'kcal'},
          },
        },
        'input_sets': [
          {
            'preparation': 'as_sold',
            'source': 'packaging',
            'per': '100ml',
            'nutrients': {
              'energy-kcal': {'value': 42, 'unit': 'kcal'},
              'caffeine': {'value': 90, 'unit': 'mg'},
              'vitamin-b9': {'value': 0.08, 'unit': 'mg'},
            },
          },
        ],
      },
    })!;
    expect(food['basis'], 'ml');
    expect(food['portionAmount'], 330);
    expect(food['nutrients'], {
      'kcal': 42,
      'caffeine': 90,
      'vitaminB9': closeTo(80, 0.000001),
    });
  });
}
