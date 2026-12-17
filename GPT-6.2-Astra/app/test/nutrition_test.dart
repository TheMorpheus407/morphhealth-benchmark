import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/nutrition.dart';
import 'package:morphhealth/core/store.dart';
import 'package:morphhealth/nutrition.dart';
import 'package:morphhealth/shared.dart';

void main() {
  const date = '2026-09-23';
  final food = <String, dynamic>{
    'id': 'food-1',
    'source': 'custom',
    'name': 'Haferdrink',
    'baseUnit': 'ml',
    'portion': 200,
    'nutrients': {'kcal': 50, 'protein': 0, 'caffeine': 4, 'vitaminB12': 1.25},
  };
  final meal = <String, dynamic>{
    'id': 'm1',
    'food': food,
    'date': date,
    'time': '08:01',
    'amount': 1.5,
    'unit': 'portion',
    'meal': 'breakfast',
  };
  test('Per-100 scale, snapshots, incomplete coverage, water and caffeine', () {
    final other = <String, dynamic>{
      ...food,
      'id': 'food-2',
      'nutrients': <String, dynamic>{'sugar': 3},
    };
    final d = emptyDocument();
    d['foods'] = [
      {
        ...food,
        'name': 'Umbenannt',
        'nutrients': {'kcal': 1},
      },
    ];
    d['meals'] = [
      meal,
      {
        ...meal,
        'id': 'm2',
        'time': '07:00',
        'food': other,
        'amount': 50,
        'unit': 'ml',
      },
      {...meal, 'id': 'm3', 'date': '2026-09-22'},
    ];
    d['drinks'] = [
      {
        'id': 'd1',
        'time': '07:00',
        'date': date,
        'amount': 300,
        'kind': 'water',
      },
      {
        'id': 'd2',
        'date': date,
        'time': '08:20',
        'amount': 25,
        'kind': 'caffeine',
      },
    ];
    validateDocument(d);
    final result = nutritionDay(d, date);
    expect(result['totals'], containsPair('kcal', 150.0));
    expect(result['totals']['protein'], 0.0);
    expect(result['totals']['sugar'], 1.5);
    expect(result['totals']['sodium'], null);
    expect(result['totals']['vitaminB12'], 3.75);
    expect(result['totals']['water'], 300);
    expect(result['totals']['caffeine'], 37);
    expect(result['knownCounts']['protein'], 1);
    expect(result['meals'][0]['id'], 'm2');
    expect(nutritionDay(d, '2026-09-21')['totals']['kcal'], 0);
    expect(
      () => validateNutritionRow('meals', {...meal, 'unit': 'g'}),
      throwsFormatException,
    );
    expect(() => validateGoals({'water': -1}), throwsFormatException);
  });
  test(
    'All declared micronutrients convert both OFF representations to display units',
    () {
      final massFactor = {'g': 1.0, 'mg': 0.001, 'µg': 0.000001};
      final legacy = {
        'code': '0123456789012',
        'nutrition_data_per': '100ml',
        'serving_quantity': 80,
        'serving_quantity_unit': 'ml',
        'nutriments': {
          for (final n in nutrients)
            '${n.off}_100g': n.key == 'kcal' ? 20 : 20 * massFactor[n.unit]!,
          for (final n in nutrients) '${n.off}_unit': n.unit,
        },
      };
      final v3 = {
        'code': '0123456789012',
        'nutrition': {
          'aggregated_set': {
            'per': '100ml',
            'preparation': 'as_sold',
            'nutrients': {
              for (final n in nutrients) n.off: {'unit': n.unit, 'value': 20},
            },
          },
        },
      };
      expect(nutrients.length, 31);
      for (final product in [legacy, v3]) {
        final f = normalizeOffFood(product)!;
        validateNutritionRow('foods', f);
        expect(f['id'], 'off-0123456789012');
        expect(f['baseUnit'], 'ml');
        for (final n in nutrients) {
          expect(f['nutrients'][n.key], closeTo(20, 1e-9), reason: n.key);
        }
      }
      expect(normalizeOffFood(legacy)!['portion'], 80);
      final partial = normalizeOffFood({
        'code': '12',
        'nutriments': {
          'energy-kj_100g': 418.4,
          'fat_100g': 0,
          'fiber_100g': 'unknown',
        },
      });
      expect(partial!['nutrients'], {'kcal': closeTo(100, 1e-9), 'fat': 0.0});
    },
  );
  test('API protects origin and handles invalid input before HTTP', () async {
    expect(() => FoodApi('http://localhost', 'test'), throwsFormatException);
    final api = FoodApi('https://localhost', 'test');
    await expectLater(api.lookup('1234/something'), throwsFormatException);
    await expectLater(api.search('', 1), throwsFormatException);
    await expectLater(api.search('valid', 0), throwsFormatException);
  });
  testWidgets(
    'Water quick entry, water edit and goal management share the diary state',
    (tester) async {
      tester.view.physicalSize = const Size(460, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = AppModel(emptyDocument(), (d) async => validateDocument(d));
      await tester.pumpWidget(
        ModelScope(
          model: model,
          child: MaterialApp(home: const NutritionPage(date: date)),
        ),
      );
      await tester.tap(find.text('+ 250 ml'));
      await tester.pumpAndSettle();
      expect(model.rows('drinks').single['amount'], 250);
      await tester.tap(find.byTooltip('Wassermenge eingeben'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '125,5');
      await tester.tap(find.text('Eintrag speichern'));
      await tester.pumpAndSettle();
      expect(nutritionDay(model.doc, date)['totals']['water'], 375.5);
      await tester.tap(find.byTooltip('Tagesziele'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '1200');
      await tester.tap(find.text('Ziele speichern'));
      await tester.pumpAndSettle();
      expect(model.settings['goals']['water'], 1200);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Add custom food, log a portion, change catalog while preserving journal snapshot',
    (tester) async {
      tester.view.physicalSize = const Size(450, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = AppModel(emptyDocument(), (d) async => validateDocument(d));
      await tester.pumpWidget(
        ModelScope(
          model: model,
          child: MaterialApp(home: const NutritionPage(date: date)),
        ),
      );
      await tester.tap(find.text('Essen eintragen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eigenes Lebensmittel'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name des Lebensmittels'),
        'Müsli',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Portionsgröße (optional)'),
        '50',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Energie'),
        '340',
      );
      await tester.tap(find.text('Lebensmittel speichern'));
      await tester.pumpAndSettle();
      expect(model.rows('foods').single['portion'], 50);
      await tester.tap(find.byTooltip('Als Favorit merken'));
      await tester.pumpAndSettle();
      expect(model.rows('foods').single['favorite'], true);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Menge'),
        '1,5',
      );
      await tester.tap(find.text('Eintrag speichern'));
      await tester.pumpAndSettle();
      expect(nutritionDay(model.doc, date)['totals']['kcal'], 255);
      final original = model.rows('foods').single;
      await model.put('foods', {
        ...original,
        'nutrients': {'kcal': 300},
      });
      await tester.pumpAndSettle();
      expect(nutritionDay(model.doc, date)['totals']['kcal'], 255);
      expect(find.text('255 kcal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'OFF ranks as-sold sources, keeps density separate and rescales serving labels',
    () {
      final f = normalizeOffFood({
        'code': '0123456789012',
        'serving_quantity': 35,
        'serving_quantity_unit': 'g',
        'nutrition_data_per': '100g',
        'nutriments': {'sugars_100g': 9},
        'nutrition': {
          'input_sets': [
            {
              'source': 'estimate',
              'preparation': 'as_sold',
              'per': '100g',
              'nutrients': {
                'sugars': {'unit': 'g', 'value': 7},
                'energy-kcal': {'unit': 'kcal', 'value': 300},
              },
            },
            {
              'source': 'packaging',
              'preparation': 'prepared',
              'per': '100ml',
              'nutrients': {
                'sugars': {'unit': 'g', 'value': 8},
              },
            },
            {
              'source': 'manufacturer',
              'preparation': 'as_sold',
              'per': 'serving',
              'per_quantity': 250,
              'per_unit': 'ml',
              'nutrients': {
                'energy-kcal': {'unit': 'kcal', 'value_computed': 123},
                'energy-kj': {'unit': 'kJ', 'value': 418.4},
                'vitamin-b12': {'unit': 'μg', 'value': 2.5},
                'sodium': {'unit': 'mg', 'value_computed': 25},
              },
            },
          ],
        },
      })!;
      expect(f['baseUnit'], 'ml');
      expect(f['portion'], null);
      expect(f['nutrients']['vitaminB12'], 1.0);
      expect(f['nutrients']['sodium'], 10.0);
      expect(f['nutrients']['kcal'], closeTo(40, 1e-9));
      expect(f['nutrients'].containsKey('sugar'), false);
    },
  );
  testWidgets(
    'At 200% text, an offline favourite can be logged, repeated, edited and deleted',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> reveal(Finder finder) async {
        for (
          var i = 0;
          i < 30 && finder.hitTestable().evaluate().isEmpty;
          i++
        ) {
          await tester.drag(find.byType(ListView).first, const Offset(0, -250));
          await tester.pumpAndSettle();
        }
        expect(finder.hitTestable(), findsAtLeastNWidgets(1));
      }

      final doc = emptyDocument();
      doc['settings']['language'] = 'en';
      doc['foods'] = [
        {...food, 'source': 'off', 'favorite': true},
      ];
      doc['meals'] = [
        {...meal, 'date': '2026-09-21'},
      ];
      final model = AppModel(doc, (d) async => validateDocument(d));
      await tester.pumpWidget(
        ModelScope(
          model: model,
          child: MaterialApp(
            theme: journalTheme(),
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(
                c,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: const NutritionPage(date: date),
          ),
        ),
      );
      await tester.tap(find.text('Log food'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Favourites'));
      await tester.tap(find.text('Favourites'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Haferdrink'));
      await tester.tap(find.text('Haferdrink'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();
      expect(nutritionDay(model.doc, date)['totals']['kcal'], 100);
      await tester.tap(find.text('Log food'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Repeat'));
      await tester.tap(find.text('Repeat'));
      await tester.pumpAndSettle();
      final previous = find.textContaining('1.5 serv.');
      await reveal(previous);
      await tester.tap(previous);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();
      expect(nutritionDay(model.doc, date)['totals']['kcal'], 250);
      await reveal(find.text('Haferdrink'));
      await tester.tap(find.text('Haferdrink').hitTestable().first);
      await tester.pumpAndSettle();
      await reveal(find.widgetWithText(TextFormField, 'Amount'));
      await tester.enterText(find.widgetWithText(TextFormField, 'Amount'), '2');
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();
      final dayMeals = model.rows('meals').where((r) => r['date'] == date);
      expect(dayMeals.where((r) => r['amount'] == 2).length, 1);
      await reveal(find.text('Haferdrink'));
      await tester.tap(find.text('Haferdrink').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete entry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(model.rows('meals').where((r) => r['date'] == date).length, 1);
      expect(model.settings['online'], false);
      expect(tester.takeException(), isNull);
    },
  );
}
