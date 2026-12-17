import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core.dart';
import 'package:morphhealth/nutrition.dart';

const _day = '2024-02-29';

Json _meal(Json food, String unit, num amount, {String id = 'one'}) => {
  'id': id,
  'kind': 'meal',
  'date': _day,
  'time': '19:22',
  'meal': 'snack',
  'unit': unit,
  'amount': amount,
  'food': food,
};

Json _structured(Json nutrients, {String per = '100ml'}) => offFood({
  'code': '0012345',
  'product_name_de': '  Test  ',
  'brands': 'Hersteller',
  'nutrition': {
    'aggregated_set': {
      'per': per,
      'preparation': 'as_sold',
      'nutrients': nutrients,
    },
  },
});

void main() {
  test(
    '31 named nutrients scale exactly once per serving and aggregate on one date',
    () {
      expect(nutrientKeys.length, 31);
      expect(nutrientKeys.toSet().length, 31);
      for (final key in nutrientKeys) {
        expect(nutrientName(key, true), isNotEmpty);
        expect(nutrientName(key, false), isNotEmpty);
        expect(nutrientMax(key, 'g'), greaterThanOrEqualTo(100));
      }
      final food = {
        'id': 'a',
        'source': 'custom',
        'name': 'Müsli',
        'favorite': false,
        'unit': 'g',
        'serving': 50,
        'nutrients': {
          for (final key in nutrientKeys) key: nutrientKeys.indexOf(key) + 1,
        },
      };
      final entries = [
        _meal(food, 'serving', 1.5),
        _meal(food, 'g', 125, id: 'two'),
        {..._meal(food, 'g', 100, id: 'three'), 'date': '2024-03-01'},
      ];
      expect(validationError({...emptyDocument(), 'entries': entries}), isNull);
      final day = nutritionDay(entries, _day);
      expect(day['meals'], hasLength(2));
      expect(day['missing'], isEmpty);
      for (final key in nutrientKeys) {
        final original = nutrientKeys.indexOf(key) + 1;
        expect(day['totals'][key], original * 2, reason: key);
        expect(day['meals'][0]['nutrients'][key], original * .75, reason: key);
      }
    },
  );

  test(
    'density works in both directions and is required when changing basis',
    () {
      final base = <String, dynamic>{
        'unit': 'g',
        'nutrients': {'fat': 10},
      };
      expect(() => mealNutrients(_meal(base, 'ml', 50)), throwsFormatException);
      expect(
        () => mealNutrients(_meal(base, 'serving', 1)),
        throwsFormatException,
      );
      expect(
        () => mealNutrients(_meal(base, 'g', double.infinity)),
        throwsFormatException,
      );
      expect(() => mealNutrients(_meal(base, 'g', -1)), throwsFormatException);
      expect(
        () => mealNutrients(_meal(base, 'unknown', 1)),
        throwsFormatException,
      );
      base['density'] = 1.25;
      expect(mealNutrients(_meal(base, 'ml', 200))['fat'], 25);
      base['unit'] = 'ml';
      expect(mealNutrients(_meal(base, 'g', 250))['fat'], 20);
    },
  );

  test(
    'partial totals distinguish missing reports from zero, include caffeine once',
    () {
      final drink = _structured({
        'caffeine': {'unit': 'g', 'value': .032},
        'energy-kcal': {'value': '0', 'unit': 'kcal'},
        'calcium': {'value': .12, 'source': 'estimate', 'unit': 'g'},
      });
      final entries = <Json>[
        _meal(drink, 'ml', 250),
        _meal(_structured({}), 'g', 100, id: 'two'),
        {'kind': 'water', 'date': _day, 'amount': 200},
        {'kind': 'water', 'date': _day, 'amount': 125.5},
        {'kind': 'caffeine', 'date': _day, 'amount': 37},
        {'kind': 'weight', 'date': _day, 'kg': 78},
        {'kind': 'caffeine', 'date': '2024-02-28', 'amount': 40},
      ];
      final day = nutritionDay(entries, _day);
      expect(day['totals'], {'kcal': 0, 'calcium': 300, 'caffeine': 117});
      expect(day['estimated'], ['calcium']);
      expect(day['missing']['caffeine'], 1);
      expect(day['missing']['sugar'], 2);
      expect(day['water_ml'], 325.5);
      expect(day['extra_caffeine_mg'], 37);
      expect(day['caffeine_mg'], 117);
      final empty = nutritionDay(entries, '2024-03-01');
      expect(empty['totals'], isEmpty);
      expect(empty['water_ml'], 0);
      expect(empty['caffeine_mg'], 0);
    },
  );

  test('normalized legacy fields ignore label units and support alias IDs', () {
    final food = offFood({
      'code': '0071234',
      'nutrition_data_per': '100ml',
      'product_name': 'Milk',
      'product_name_de': 'Milch',
      'serving_size': '1 Becher (25 cl)',
      'serving_quantity': 250,
      'nutriments': {
        'vitamin-d_100g': 7.5e-7,
        'vitamin-d_unit': 'µg',
        'sodium_100g': .012,
        'sodium_unit': 'mg',
        'energy_100g': '418,4',
        'energy_unit': 'kcal',
        'vitamin-pp_100g': .002,
        'phylloquinone_100g': .000015,
        'pantothenic-acid_100g': .002,
        'biotin_100g': .00001,
        'folates_100g': .00001,
        'caffeine_serving': .08,
        'calcium_value': 120,
        'calcium_unit': 'mg',
        'proteins_100g': 0,
        'proteins_serving': 22,
        'fiber_100g': .2,
        'fiber_modifier': '~',
      },
    });
    expect(food['id'], 'off-0071234');
    expect(food['name'], 'Milch');
    expect(food['unit'], 'ml');
    expect(food['serving'], 250);
    expect(food['estimated'], ['fiber']);
    final n = food['nutrients'];
    expect(n['vitamin_d'], .75);
    expect(n['vitamin_k'], 15);
    expect(n['vitamin_b3'], 2);
    expect(n['vitamin_b5'], 2);
    expect(n['vitamin_b7'], 10);
    expect(n['vitamin_b9'], 10);
    expect(n['sodium'], 12);
    expect(n['calcium'], 120);
    expect(n['kcal'], closeTo(100, 1e-8));
    expect(n['protein'], 0);
    expect(n['caffeine'], 32);
    expect(
      validationError({
        ...emptyDocument(),
        'foods': [food],
      }),
      isNull,
    );
  });

  test(
    'v3.6 reads explicit units, prefers declarations and preserves zero',
    () {
      final food = _structured({
        'energy-kcal': {'unit': 'kcal', 'value': 51, 'value_computed': 49},
        'energy': {'unit': 'kJ', 'value': 210},
        'fat': {'unit': 'g', 'value': 0},
        'proteins': {'unit': 'g', 'value': 3.5},
        'carbohydrates': {'unit': 'g', 'value': 4.5},
        'vitamin-b12': {'unit': 'μg', 'value': .35},
        'vitamin-b9': {'unit': 'µg', 'value': 4},
        'calcium': {'unit': 'mg', 'value': 129},
        'iron': {'unit': 'mg', 'value': .1, 'source': 'estimate'},
        'niacin': {'unit': 'g', 'value': .0025},
        'vitamin-pp': {'unit': 'mg', 'value': 1, 'source': 'estimate'},
        'saturated-fat': {'unit': 'g', 'value': 0},
      });
      expect(food['estimated'], ['iron']);
      expect(food['nutrients'], {
        'kcal': 51,
        'fat': 0,
        'protein': 3.5,
        'carbs': 4.5,
        'vitamin_b12': .35,
        'vitamin_b9': 4,
        'calcium': 129,
        'iron': .1,
        'vitamin_b3': 2.5,
        'saturated_fat': 0,
      });
    },
  );

  test('v3.6 can use an as-sold serving when the aggregate is prepared', () {
    final food = offFood({
      'code': 123456,
      'nutrition': {
        'aggregated_set': {
          'per': '100g',
          'preparation': 'prepared',
          'nutrients': {
            'fat': {'value': 25, 'unit': 'g'},
          },
        },
        'input_sets': [
          {
            'per': 'serving',
            'per_quantity': 25,
            'per_unit': 'g',
            'preparation': 'as_sold',
            'nutrients': {
              'proteins': {'value': 2, 'unit': 'g'},
            },
          },
        ],
      },
    });
    expect(food['unit'], 'g');
    expect(food['serving'], 25);
    expect(food['nutrients'], {'protein': 8});
    expect(mealNutrients(_meal(food, 'serving', 1)), {'protein': 2});
  });

  test('implausible, bounded, mismatched and malformed data stay unknown', () {
    final food = _structured({
      'energy-kcal': {'unit': 'kcal', 'value': -15},
      'vitamin-d': {'unit': 'IU', 'value': 80},
      'fat': {'value': 'NaN'},
      'proteins': {'value': 1.5, 'modifier': '<'},
      'carbohydrates': {'value': '1e900'},
      'fiber': {'value': 101},
      'saturated-fat': {
        'value': [5],
      },
      'salt': {'value': .1, 'unit': 'g'},
      'sodium': {'value': 40, 'unit': 'g'},
      'iron': {'value_computed': 5, 'unit': 'mg'},
      'vitamin-a': {'unit': 'mg', 'value': null},
    }, per: '100g');
    expect(food['nutrients'], {'salt': .1});
    final mismatch = offFood({
      'code': '1234',
      'serving_size': '1 Dose (200 ml)',
      'nutrition_data_per': '100g',
    });
    expect(mismatch.containsKey('serving'), isFalse);
    expect(mismatch['nutrients'], isEmpty);
    expect(() => offFood({'code': 'abc'}), throwsFormatException);
  });

  test(
    'reject malformed settings, searches and identifiers before networking',
    () async {
      for (final origin in [
        'http://localhost',
        'https://host/path',
        'https://who@host',
        'https://host?key=value',
      ]) {
        expect(() => FoodApi(origin, 'test'), throwsFormatException);
      }
      expect(
        () => FoodApi('https://localhost', 'test\r\n'),
        throwsFormatException,
      );
      final api = FoodApi('https://localhost', 'test');
      for (final code in ['', '..', '1234?x', '1 234', '123']) {
        await expectLater(api.lookup(code), throwsFormatException);
      }
      await expectLater(api.search(' ', 1), throwsFormatException);
      await expectLater(api.search('x', 0), throwsFormatException);
    },
  );
}
