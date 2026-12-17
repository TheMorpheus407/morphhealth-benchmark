import 'dart:convert';
import 'dart:io';

import 'package:morphhealth_core/src/model/nutrients.dart';
import 'package:morphhealth_core/src/nutrition/off_normalizer.dart';
import 'package:morphhealth_core/src/nutrition/off_nutrients.dart';
import 'package:test/test.dart';

Map<String, Object?> _fixture(String name) {
  final file = File('test/fixtures/$name');
  return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
}

Map<String, Object?> _product(String name) =>
    _fixture(name)['product'] as Map<String, Object?>;

void main() {
  group('Einheitenumrechnung', () {
    test('rechnet Masseneinheiten in kanonische Einheiten um', () {
      expect(
        convertOffValue(value: 0.0043, unit: 'g', nutrient: Nutrient.iron).value,
        closeTo(4.3, 1e-9),
      );
      expect(
        convertOffValue(value: 0.0006, unit: 'g', nutrient: Nutrient.vitaminB1).value,
        closeTo(0.6, 1e-9),
      );
      expect(
        convertOffValue(value: 0.008, unit: 'g', nutrient: Nutrient.sodium).value,
        closeTo(8, 1e-9),
      );
      expect(
        convertOffValue(value: 0.00002, unit: 'g', nutrient: Nutrient.vitaminB12).value,
        closeTo(20, 1e-9),
      );
      expect(
        convertOffValue(value: 120, unit: 'µg', nutrient: Nutrient.vitaminA).value,
        closeTo(120, 1e-9),
      );
      expect(
        convertOffValue(value: 1.5, unit: 'mg', nutrient: Nutrient.zinc).value,
        closeTo(1.5, 1e-9),
      );
    });

    test('rechnet Energie um', () {
      expect(
        convertOffValue(value: 372, unit: 'kcal', nutrient: Nutrient.energyKcal).value,
        closeTo(372, 1e-9),
      );
      expect(
        convertOffValue(value: 1566, unit: 'kJ', nutrient: Nutrient.energyKcal).value,
        closeTo(374.28, 0.01),
      );
    });

    test('lehnt unbekannte Einheiten und unplausible Werte ab', () {
      expect(
        convertOffValue(value: 1, unit: 'IU', nutrient: Nutrient.protein).status,
        OffValueStatus.unknownUnit,
      );
      expect(
        convertOffValue(value: 1, unit: null, nutrient: Nutrient.protein).status,
        OffValueStatus.unknownUnit,
      );
      expect(
        convertOffValue(value: 5000, unit: 'kcal', nutrient: Nutrient.energyKcal).status,
        OffValueStatus.implausible,
      );
      expect(
        convertOffValue(value: -1, unit: 'g', nutrient: Nutrient.protein).status,
        OffValueStatus.implausible,
      );
    });

    test('rechnet International Units für Vitamine um', () {
      expect(
        convertOffValue(value: 400, unit: 'IU', nutrient: Nutrient.vitaminD).value,
        closeTo(10, 1e-9),
      );
      expect(
        convertOffValue(value: 1000, unit: 'IU', nutrient: Nutrient.vitaminA).value,
        closeTo(300, 1e-9),
      );
    });
  });

  group('strukturierte Antwort (Produktabruf)', () {
    test('Haferflocken: Werte je 100 g in kanonischen Einheiten', () {
      final draft = OffNormalizer.normalize(_product('product_oats.json'), locale: 'de')!;
      expect(draft.barcode, '20003166');
      expect(draft.name, 'Haferflocken');
      expect(draft.names['de'], 'Haferflocken');
      expect(draft.names['en'], "FLOCONS D'AVOINE");
      expect(draft.brand, 'Crownfield');
      expect(draft.per100ml, isNull);
      final per100g = draft.per100g!;
      expect(per100g[Nutrient.energyKcal], closeTo(372, 1e-6));
      expect(per100g[Nutrient.protein], closeTo(13.5, 1e-6));
      expect(per100g[Nutrient.carbohydrates], closeTo(58.7, 1e-6));
      expect(per100g[Nutrient.fat], closeTo(7, 1e-6));
      expect(per100g[Nutrient.fiber], closeTo(10, 1e-6));
      expect(per100g[Nutrient.salt], closeTo(0.02, 1e-6));
      expect(per100g[Nutrient.sodium], closeTo(8, 1e-6));
      expect(per100g[Nutrient.iron], closeTo(4.3, 1e-6));
      expect(per100g[Nutrient.vitaminB1], closeTo(0.6, 1e-6));
      expect(draft.portionGrams, closeTo(100, 1e-6));
      expect(draft.perPortion, isNotNull);
      expect(draft.perPortion![Nutrient.energyKcal], closeTo(372, 1e-6));
      expect(draft.valueNotes, isNot(contains('per_100ml')));
      expect(draft.stats['shape'], 'structured');
    });

    test('Cola: Werte je 100 ml, keine Werte je 100 g', () {
      final draft = OffNormalizer.normalize(_product('product_cola.json'), locale: 'de')!;
      expect(draft.name, 'Coca Cola');
      expect(draft.per100g, isNull);
      expect(draft.per100ml, isNotNull);
      expect(draft.per100ml![Nutrient.energyKcal], closeTo(45, 1e-6));
      expect(draft.per100ml![Nutrient.carbohydrates], closeTo(11.2, 1e-6));
      expect(draft.valueNotes, contains('per_100ml'));
      expect(draft.portionMilliliters, closeTo(100, 1e-6));
    });

    test('Thunfisch: zubereitete Werte und Portionsbasis', () {
      final draft =
          OffNormalizer.normalize(_product('product_tuna_serving.json'), locale: 'de')!;
      expect(draft.per100g![Nutrient.energyKcal], closeTo(109, 1e-6));
      expect(draft.per100g![Nutrient.protein], closeTo(24.9, 1e-6));
      expect(draft.valueNotes, contains('prepared'));
      expect(draft.portionGrams, closeTo(100, 1e-6));
    });

    test('Produkt ohne Nährwerte bleibt verwertbar', () {
      final draft =
          OffNormalizer.normalize(_product('product_no_nutrition.json'), locale: 'de')!;
      expect(draft.name, 'Kaffe');
      expect(draft.hasNutrients, isFalse);
      expect(draft.per100g, isNull);
      expect(draft.per100ml, isNull);
      expect(draft.perPortion, isNull);
    });

    test('ohne Namen ist das Produkt unbrauchbar', () {
      expect(OffNormalizer.normalize(<String, Object?>{'code': '1'}), isNull);
    });
  });

  group('flache Antwort (Suche)', () {
    test('Haferflocken: flache Nährwerte werden umgerechnet', () {
      final search = _fixture('search_oats.json');
      final products = (search['products'] as List<Object?>)
          .cast<Map<String, Object?>>();
      final draft = OffNormalizer.normalize(products.first, locale: 'de')!;
      expect(draft.barcode, '20003166');
      expect(draft.name, 'Haferflocken');
      expect(draft.per100g![Nutrient.energyKcal], closeTo(372, 1e-6));
      expect(draft.per100g![Nutrient.iron], closeTo(4.3, 1e-6));
      expect(draft.per100g![Nutrient.magnesium], closeTo(5.8, 1e-6));
      expect(draft.stats['shape'], 'flat');
      expect(draft.stats['skipped_unknown_unit'], 0);
    });

    test('Cola: Suchindex deklariert 100 g, Portion in ml', () {
      final search = _fixture('search_cola.json');
      final products = (search['products'] as List<Object?>)
          .cast<Map<String, Object?>>();
      final draft = OffNormalizer.normalize(products.first, locale: 'de')!;
      expect(draft.per100g![Nutrient.energyKcal], closeTo(42, 1e-6));
      expect(draft.valueNotes, contains('basis_maybe_100ml'));
      expect(draft.portionMilliliters, closeTo(250, 1e-6));
    });

    test('erkennt Werte, die in Wahrheit je Portion gelten', () {
      final flat = <String, Object?>{
        'energy-kcal_100g': 250.0,
        'energy-kcal_serving': 250.0,
        'energy-kcal_unit': 'kcal',
        'proteins_100g': 10.0,
        'proteins_serving': 10.0,
        'proteins_unit': 'g',
      };
      final draft = OffNormalizer.normalize(<String, Object?>{
        'code': '1234567890123',
        'product_name': 'Testriegel',
        'brands': 'Test',
        'nutriments': flat,
        'nutrition_data_per': 'serving',
        'serving_quantity': 50.0,
        'serving_quantity_unit': 'g',
        'serving_size': '50 g',
      }, locale: 'de')!;
      expect(draft.valueNotes, contains('serving_values'));
      expect(draft.perPortion![Nutrient.energyKcal], closeTo(250, 1e-6));
      expect(draft.per100g![Nutrient.energyKcal], closeTo(500, 1e-6));
    });

    test('verwirft unplausible Werte und zählt sie', () {
      final draft = OffNormalizer.normalize(<String, Object?>{
        'code': '1234567890123',
        'product_name': 'Test',
        'nutriments': <String, Object?>{
          'energy-kcal_100g': 5000.0,
          'energy-kcal_unit': 'kcal',
          'proteins_100g': 12.0,
          'proteins_unit': 'g',
          'iron_100g': 1.0,
          'iron_unit': 'unknown',
        },
        'nutrition_data_per': '100g',
      }, locale: 'de')!;
      expect(draft.per100g!.containsKey(Nutrient.energyKcal), isFalse);
      expect(draft.per100g![Nutrient.protein], closeTo(12, 1e-6));
      expect(draft.per100g!.containsKey(Nutrient.iron), isFalse);
      expect(draft.stats['skipped_implausible'], 1);
      expect(draft.stats['skipped_unknown_unit'], 1);
    });

    test('bevorzugt die deutsche Bezeichnung', () {
      final draft = OffNormalizer.normalize(<String, Object?>{
        'code': '1',
        'product_name': 'Rolled oats',
        'product_name_de': 'Haferflocken',
        'product_name_en': 'Rolled oats',
        'generic_name_de': 'Haferflocken zart',
      }, locale: 'de')!;
      expect(draft.name, 'Haferflocken');
      expect(draft.nameForLocale('en'), 'Rolled oats');
      expect(draft.names['de'], 'Haferflocken');
    });
  });
}
