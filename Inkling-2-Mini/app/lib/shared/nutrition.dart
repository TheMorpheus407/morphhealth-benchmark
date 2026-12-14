// Alle Nährstoffwerte werden intern in Gramm (Energie in kcal)
// pro 100 g bzw. 100 ml geführt. Fehlende Werte sind null (unbekannt).

class Nutrient {
  final String key;
  final String displayUnit; // 'kcal' | 'g' | 'mg' | 'µg'
  final double factor; // Gramm in Anzeigeeinheit

  const Nutrient(this.key, this.displayUnit, this.factor);

  double displayValue(double grams) => grams * factor;
}

class Nutrients {
  static const energy = Nutrient('energyKcal', 'kcal', 1.0);
  static const protein = Nutrient('protein', 'g', 1.0);
  static const carbs = Nutrient('carbs', 'g', 1.0);
  static const fat = Nutrient('fat', 'g', 1.0);
  static const satFat = Nutrient('satFat', 'g', 1.0);
  static const sugars = Nutrient('sugars', 'g', 1.0);
  static const fiber = Nutrient('fiber', 'g', 1.0);
  static const salt = Nutrient('salt', 'g', 1.0);
  static const sodium = Nutrient('sodium', 'mg', 1000.0);
  static const caffeine = Nutrient('caffeine', 'mg', 1000.0);

  static const vitaminA = Nutrient('vitaminA', 'µg', 1000000.0);
  static const vitaminC = Nutrient('vitaminC', 'mg', 1000.0);
  static const vitaminD = Nutrient('vitaminD', 'µg', 1000000.0);
  static const vitaminE = Nutrient('vitaminE', 'mg', 1000.0);
  static const vitaminK = Nutrient('vitaminK', 'µg', 1000000.0);

  static const b1 = Nutrient('b1', 'mg', 1000.0);
  static const b2 = Nutrient('b2', 'mg', 1000.0);
  static const b3 = Nutrient('b3', 'mg', 1000.0);
  static const b5 = Nutrient('b5', 'mg', 1000.0);
  static const b6 = Nutrient('b6', 'mg', 1000.0);
  static const b7 = Nutrient('b7', 'µg', 1000000.0);
  static const b9 = Nutrient('b9', 'µg', 1000000.0);
  static const b12 = Nutrient('b12', 'µg', 1000000.0);

  static const calcium = Nutrient('calcium', 'mg', 1000.0);
  static const iron = Nutrient('iron', 'mg', 1000.0);
  static const magnesium = Nutrient('magnesium', 'mg', 1000.0);
  static const potassium = Nutrient('potassium', 'mg', 1000.0);
  static const zinc = Nutrient('zinc', 'mg', 1000.0);
  static const selenium = Nutrient('selenium', 'µg', 1000000.0);
  static const iodine = Nutrient('iodine', 'µg', 1000000.0);
  static const phosphorus = Nutrient('phosphorus', 'mg', 1000.0);

  static const macros = [
    energy, protein, carbs, fat, satFat, sugars, fiber, salt, sodium, caffeine
  ];
  static const vitamins = [
    vitaminA, vitaminC, vitaminD, vitaminE, vitaminK,
    b1, b2, b3, b5, b6, b7, b9, b12
  ];
  static const minerals = [
    calcium, iron, magnesium, potassium, zinc, selenium, iodine, phosphorus
  ];
  static const all = [...macros, ...vitamins, ...minerals];
  static const allKeys = {
    'energyKcal', 'protein', 'carbs', 'fat', 'satFat', 'sugars', 'fiber', 'salt', 'sodium', 'caffeine',
    'vitaminA', 'vitaminC', 'vitaminD', 'vitaminE', 'vitaminK',
    'b1', 'b2', 'b3', 'b5', 'b6', 'b7', 'b9', 'b12',
    'calcium', 'iron', 'magnesium', 'potassium', 'zinc', 'selenium', 'iodine', 'phosphorus',
  };
  static Nutrient byKey(String key) {
    for (final n in all) {
      if (n.key == key) return n;
    }
    throw ArgumentError('Unknown nutrient key: $key');
  }
}

/// Nutrientwerte pro 100 g/ml, je nach Feld optional (null = unbekannt).
class NutrientValues {
  final Map<String, double?> values;

  NutrientValues(Map<String, double?> values)
      : values = {for (final n in Nutrients.all) n.key: values[n.key]};

  NutrientValues.empty()
      : values = {for (final n in Nutrients.all) n.key: null};

  double? operator [](String key) => values[key];

  NutrientValues scaled(double multiplier) {
    return NutrientValues({
      for (final key in values.keys)
        key: values[key] == null ? null : values[key]! * multiplier,
    });
  }

  NutrientValues added(NutrientValues other) {
    return NutrientValues({
      for (final key in values.keys)
        key: _sum(values[key], other[key]),
    });
  }

  static double? _sum(double? a, double? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a + b;
  }

  bool get isEmpty => values.values.every((v) => v == null);
  bool get isAllZero =>
      values.values.every((v) => v == null || v == 0);

  Map<String, double?> toJson() => {for (final e in values.entries) e.key: e.value};

  static NutrientValues fromJson(Map<String, dynamic> json) {
    final out = <String, double?>{};
    for (final n in Nutrients.all) {
      final v = json[n.key];
      out[n.key] = v == null ? null : double.tryParse(v.toString());
    }
    return NutrientValues(out);
  }
}

/// Anzeigeformatierung: Werte in Gramm werden in die Anzeigeeinheit umgerechnet.
String displayNutrientValue(String key, double grams, [String? locale]) {
  final nutrient = Nutrients.byKey(key);
  final v = nutrient.displayValue(grams);
  final abs = v.abs();
  String formatted;
  if (nutrient.displayUnit == 'kcal' || abs >= 100) {
    formatted = abs.toStringAsFixed(0);
  } else if (abs >= 10) {
    formatted = abs.toStringAsFixed(1);
  } else {
    formatted = abs.toStringAsFixed(2);
  }
  return '$formatted ${nutrient.displayUnit}';
}

/// Anzeige-String für eine Nutrient-Angabe, inkl. des null-Sonderfalls.
String displayNutrient(String key, double? grams, [String? locale]) {
  if (grams == null) return '—';
  return displayNutrientValue(key, grams, locale);
}
