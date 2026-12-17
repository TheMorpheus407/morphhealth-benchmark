/// Zuordnung der Open-Food-Facts-Nährstoffkennungen und Einheitenumrechnung.
library;

import '../model/nutrients.dart';
import '../util/json.dart';

/// Kandidaten-Kennungen je kanonischem Nährstoff, in absteigender Priorität.
///
/// Die Reihenfolge ist wichtig, weil manche Produkte denselben Nährstoff unter
/// mehreren Namen führen (z. B. Niacin als `vitamin-b3` oder `vitamin-pp`).
const Map<Nutrient, List<String>> kOffNutrientIds = <Nutrient, List<String>>{
  Nutrient.energyKcal: <String>['energy-kcal'],
  Nutrient.protein: <String>['proteins'],
  Nutrient.carbohydrates: <String>['carbohydrates'],
  Nutrient.fat: <String>['fat'],
  Nutrient.saturatedFat: <String>['saturated-fat'],
  Nutrient.sugar: <String>['sugars'],
  Nutrient.fiber: <String>['fiber'],
  Nutrient.salt: <String>['salt'],
  Nutrient.sodium: <String>['sodium'],
  Nutrient.caffeine: <String>['caffeine'],
  Nutrient.vitaminA: <String>['vitamin-a'],
  Nutrient.vitaminC: <String>['vitamin-c'],
  Nutrient.vitaminD: <String>['vitamin-d'],
  Nutrient.vitaminE: <String>['vitamin-e'],
  Nutrient.vitaminK: <String>['vitamin-k', 'phylloquinone'],
  Nutrient.vitaminB1: <String>['vitamin-b1'],
  Nutrient.vitaminB2: <String>['vitamin-b2'],
  Nutrient.vitaminB3: <String>['vitamin-b3', 'vitamin-pp'],
  Nutrient.vitaminB5: <String>['vitamin-b5', 'pantothenic-acid'],
  Nutrient.vitaminB6: <String>['vitamin-b6'],
  Nutrient.vitaminB7: <String>['vitamin-b7', 'biotin'],
  Nutrient.vitaminB9: <String>['vitamin-b9', 'folates', 'folic-acid'],
  Nutrient.vitaminB12: <String>['vitamin-b12'],
  Nutrient.calcium: <String>['calcium'],
  Nutrient.iron: <String>['iron'],
  Nutrient.magnesium: <String>['magnesium'],
  Nutrient.potassium: <String>['potassium'],
  Nutrient.zinc: <String>['zinc'],
  Nutrient.selenium: <String>['selenium'],
  Nutrient.iodine: <String>['iodine'],
  Nutrient.phosphorus: <String>['phosphorus'],
};

/// Umrechnungsfaktoren nach Gramm für Masseneinheiten.
const Map<String, double> _massToGrams = <String, double>{
  'kg': 1000,
  'g': 1,
  'mg': 0.001,
  'µg': 0.000001,
  'μg': 0.000001,
  'ug': 0.000001,
  'mcg': 0.000001,
  'ng': 0.000000001,
};

/// International Units für Vitamine, in kanonischer Einheit.
const Map<Nutrient, double> _iuToCanonical = <Nutrient, double>{
  Nutrient.vitaminA: 0.3, // µg Retinoläquivalent
  Nutrient.vitaminD: 0.025, // µg
  Nutrient.vitaminE: 0.67, // mg alpha-Tocopherol
};

/// Plausibilitätsgrenzen je 100 g in kanonischer Einheit.
///
/// Werte oberhalb dieser Grenzen stammen in der Praxis aus fehlerhaften
/// Eingaben in der Quelldatenbank und werden verworfen.
const Map<Nutrient, double> kPlausibleMaximumPer100 = <Nutrient, double>{
  Nutrient.energyKcal: 1000,
  Nutrient.protein: 100,
  Nutrient.carbohydrates: 100,
  Nutrient.fat: 100,
  Nutrient.saturatedFat: 100,
  Nutrient.sugar: 100,
  Nutrient.fiber: 100,
  Nutrient.salt: 100,
  Nutrient.sodium: 40000,
  Nutrient.caffeine: 20000,
  Nutrient.vitaminA: 100000,
  Nutrient.vitaminC: 5000,
  Nutrient.vitaminD: 10000,
  Nutrient.vitaminE: 5000,
  Nutrient.vitaminK: 100000,
  Nutrient.vitaminB1: 2000,
  Nutrient.vitaminB2: 2000,
  Nutrient.vitaminB3: 2000,
  Nutrient.vitaminB5: 2000,
  Nutrient.vitaminB6: 2000,
  Nutrient.vitaminB7: 100000,
  Nutrient.vitaminB9: 100000,
  Nutrient.vitaminB12: 100000,
  Nutrient.calcium: 50000,
  Nutrient.iron: 5000,
  Nutrient.magnesium: 20000,
  Nutrient.potassium: 100000,
  Nutrient.zinc: 5000,
  Nutrient.selenium: 100000,
  Nutrient.iodine: 100000,
  Nutrient.phosphorus: 50000,
};

/// Ergebnis einer Einheitenumrechnung.
enum OffValueStatus {
  ok,

  /// Einheit fehlt oder ist unbekannt.
  unknownUnit,

  /// Wert liegt außerhalb des plausiblen Bereichs.
  implausible,
}

/// Rechnet [value] aus [unit] in die kanonische Einheit von [nutrient] um.
OffConversion convertOffValue({
  required double value,
  required String? unit,
  required Nutrient nutrient,
}) {
  if (!value.isFinite || value < 0) {
    return const OffConversion(0, OffValueStatus.implausible);
  }
  final normalized = unit?.trim().toLowerCase() ?? '';
  double canonical;

  if (nutrient == Nutrient.energyKcal) {
    if (normalized == 'kcal' || normalized.isEmpty) {
      canonical = value;
    } else if (normalized == 'kj') {
      canonical = value / 4.184;
    } else {
      return const OffConversion(0, OffValueStatus.unknownUnit);
    }
  } else if (normalized == 'iu') {
    final factor = _iuToCanonical[nutrient];
    if (factor == null) return const OffConversion(0, OffValueStatus.unknownUnit);
    canonical = value * factor;
  } else {
    final grams = _massToGrams[normalized];
    if (grams == null) return const OffConversion(0, OffValueStatus.unknownUnit);
    switch (nutrient.unit) {
      case 'g':
        canonical = value * grams;
      case 'mg':
        canonical = value * grams * 1000;
      case 'µg':
        canonical = value * grams * 1000000;
      default:
        return const OffConversion(0, OffValueStatus.unknownUnit);
    }
  }

  final max = kPlausibleMaximumPer100[nutrient];
  if (max != null && canonical > max) {
    return const OffConversion(0, OffValueStatus.implausible);
  }
  return OffConversion(roundNutrient(canonical), OffValueStatus.ok);
}

class OffConversion {
  const OffConversion(this.value, this.status);

  final double value;
  final OffValueStatus status;

  bool get isOk => status == OffValueStatus.ok;
}

/// Liest eine Zahl aus einem Open-Food-Facts-Feld.
double? readOffNumber(Object? value) => readDouble(value);

/// Sucht die erste passende Quellkennung für [nutrient] in [candidates].
String? pickSourceId(Nutrient nutrient, Iterable<String> candidates) {
  final wanted = kOffNutrientIds[nutrient] ?? const <String>[];
  for (final id in wanted) {
    if (candidates.contains(id)) return id;
  }
  return null;
}
