/// Canonical nutrient keys, units and display names shared by the app and the
/// maintenance CLI. All values are amounts per 100 g (or per 100 ml for
/// liquids) of a food, expressed in the unit given here.
library;

class NutrientDef {
  final String key;
  final String de;
  final String en;
  final String unit;
  final bool primary;

  const NutrientDef(this.key, this.de, this.en, this.unit,
      [this.primary = false]);

  String label(String locale) => locale == 'en' ? en : de;

  Map<String, Object?> toJson() => {
        'key': key,
        'de': de,
        'en': en,
        'unit': unit,
        'primary': primary,
      };
}

const List<NutrientDef> nutrients = [
  NutrientDef('kcal', 'Energie', 'Energy', 'kcal', true),
  NutrientDef('protein_g', 'Protein', 'Protein', 'g', true),
  NutrientDef('carbs_g', 'Kohlenhydrate', 'Carbohydrates', 'g', true),
  NutrientDef('fat_g', 'Fett', 'Fat', 'g', true),
  NutrientDef('sat_fat_g', 'Gesättigte Fettsäuren', 'Saturated fat', 'g'),
  NutrientDef('sugars_g', 'Zucker', 'Sugars', 'g'),
  NutrientDef('fiber_g', 'Ballaststoffe', 'Fibre', 'g'),
  NutrientDef('salt_g', 'Salz', 'Salt', 'g'),
  NutrientDef('sodium_mg', 'Natrium', 'Sodium', 'mg'),
  NutrientDef('caffeine_mg', 'Koffein', 'Caffeine', 'mg'),
  NutrientDef('vitamin_a_ug', 'Vitamin A', 'Vitamin A', 'µg'),
  NutrientDef('vitamin_c_mg', 'Vitamin C', 'Vitamin C', 'mg'),
  NutrientDef('vitamin_d_ug', 'Vitamin D', 'Vitamin D', 'µg'),
  NutrientDef('vitamin_e_mg', 'Vitamin E', 'Vitamin E', 'mg'),
  NutrientDef('vitamin_k_ug', 'Vitamin K', 'Vitamin K', 'µg'),
  NutrientDef('vitamin_b1_mg', 'Vitamin B1', 'Vitamin B1', 'mg'),
  NutrientDef('vitamin_b2_mg', 'Vitamin B2', 'Vitamin B2', 'mg'),
  NutrientDef('vitamin_b3_mg', 'Vitamin B3', 'Vitamin B3', 'mg'),
  NutrientDef('vitamin_b5_mg', 'Vitamin B5', 'Vitamin B5', 'mg'),
  NutrientDef('vitamin_b6_mg', 'Vitamin B6', 'Vitamin B6', 'mg'),
  NutrientDef('vitamin_b7_ug', 'Vitamin B7', 'Vitamin B7', 'µg'),
  NutrientDef('vitamin_b9_ug', 'Vitamin B9', 'Vitamin B9', 'µg'),
  NutrientDef('vitamin_b12_ug', 'Vitamin B12', 'Vitamin B12', 'µg'),
  NutrientDef('calcium_mg', 'Kalzium', 'Calcium', 'mg'),
  NutrientDef('iron_mg', 'Eisen', 'Iron', 'mg'),
  NutrientDef('magnesium_mg', 'Magnesium', 'Magnesium', 'mg'),
  NutrientDef('potassium_mg', 'Kalium', 'Potassium', 'mg'),
  NutrientDef('zinc_mg', 'Zink', 'Zinc', 'mg'),
  NutrientDef('selenium_ug', 'Selen', 'Selenium', 'µg'),
  NutrientDef('iodine_ug', 'Jod', 'Iodine', 'µg'),
  NutrientDef('phosphorus_mg', 'Phosphor', 'Phosphorus', 'mg'),
];

const List<String> nutrientKeys = [
  'kcal',
  'protein_g',
  'carbs_g',
  'fat_g',
  'sat_fat_g',
  'sugars_g',
  'fiber_g',
  'salt_g',
  'sodium_mg',
  'caffeine_mg',
  'vitamin_a_ug',
  'vitamin_c_mg',
  'vitamin_d_ug',
  'vitamin_e_mg',
  'vitamin_k_ug',
  'vitamin_b1_mg',
  'vitamin_b2_mg',
  'vitamin_b3_mg',
  'vitamin_b5_mg',
  'vitamin_b6_mg',
  'vitamin_b7_ug',
  'vitamin_b9_ug',
  'vitamin_b12_ug',
  'calcium_mg',
  'iron_mg',
  'magnesium_mg',
  'potassium_mg',
  'zinc_mg',
  'selenium_ug',
  'iodine_ug',
  'phosphorus_mg',
];

NutrientDef? nutrientDef(String key) {
  for (final n in nutrients) {
    if (n.key == key) return n;
  }
  return null;
}

/// Returns a copy of [values] with all known nutrient keys present. Unknown
/// keys are kept so that a newer portable document is not silently damaged.
Map<String, double> normalizeNutrients(Map<String, double> values) {
  final result = <String, double>{
    for (final key in nutrientKeys) key: 0.0,
  };
  result.addAll(values);
  return result;
}

Map<String, double> nutrientsFromJson(Map<String, Object?> json) {
  final result = <String, double>{};
  json.forEach((key, value) {
    final number = switch (value) {
      num v => v.toDouble(),
      String v => double.tryParse(v),
      _ => null,
    };
    if (number != null) result[key] = number;
  });
  return normalizeNutrients(result);
}

Map<String, Object?> nutrientsToJson(Map<String, double> values) {
  final result = <String, Object?>{};
  for (final key in nutrientKeys) {
    final value = values[key] ?? 0.0;
    if (value != 0.0) result[key] = (value * 1000).round() / 1000;
  }
  return result;
}

/// Multiplies every nutrient by [factor] and returns a normalized map.
Map<String, double> scaleNutrients(Map<String, double> values, double factor) {
  final result = <String, double>{};
  for (final key in nutrientKeys) {
    result[key] = (values[key] ?? 0.0) * factor;
  }
  return result;
}

/// Adds [add] into [base] in place.
void addNutrients(Map<String, double> base, Map<String, double> add) {
  for (final key in nutrientKeys) {
    base[key] = (base[key] ?? 0.0) + (add[key] ?? 0.0);
  }
}
