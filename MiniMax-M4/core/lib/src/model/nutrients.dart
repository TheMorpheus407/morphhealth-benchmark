/// Nährstoffmodell.
///
/// MorphHealth führt eine feste Menge von 31 Nährstoffen in kanonischen
/// Einheiten. Die Schlüssel sind Teil des Exportformats und dürfen sich nicht
/// ändern; Anzeigenamen liefert die Oberfläche.
library;

import '../util/json.dart';

/// Gruppierung für Anzeige und Verläufe.
enum NutrientGroup {
  energy,
  macros,
  details,
  vitamins,
  minerals,
}

/// Ein Nährstoff mit stabilem Schlüssel und kanonischer Einheit.
enum Nutrient {
  energyKcal('energy_kcal', 'kcal', NutrientGroup.energy),
  protein('protein', 'g', NutrientGroup.macros),
  carbohydrates('carbohydrates', 'g', NutrientGroup.macros),
  fat('fat', 'g', NutrientGroup.macros),
  saturatedFat('saturated_fat', 'g', NutrientGroup.details),
  sugar('sugar', 'g', NutrientGroup.details),
  fiber('fiber', 'g', NutrientGroup.details),
  salt('salt', 'g', NutrientGroup.details),
  sodium('sodium', 'mg', NutrientGroup.details),
  caffeine('caffeine', 'mg', NutrientGroup.details),
  vitaminA('vitamin_a', 'µg', NutrientGroup.vitamins),
  vitaminC('vitamin_c', 'mg', NutrientGroup.vitamins),
  vitaminD('vitamin_d', 'µg', NutrientGroup.vitamins),
  vitaminE('vitamin_e', 'mg', NutrientGroup.vitamins),
  vitaminK('vitamin_k', 'µg', NutrientGroup.vitamins),
  vitaminB1('vitamin_b1', 'mg', NutrientGroup.vitamins),
  vitaminB2('vitamin_b2', 'mg', NutrientGroup.vitamins),
  vitaminB3('vitamin_b3', 'mg', NutrientGroup.vitamins),
  vitaminB5('vitamin_b5', 'mg', NutrientGroup.vitamins),
  vitaminB6('vitamin_b6', 'mg', NutrientGroup.vitamins),
  vitaminB7('vitamin_b7', 'µg', NutrientGroup.vitamins),
  vitaminB9('vitamin_b9', 'µg', NutrientGroup.vitamins),
  vitaminB12('vitamin_b12', 'µg', NutrientGroup.vitamins),
  calcium('calcium', 'mg', NutrientGroup.minerals),
  iron('iron', 'mg', NutrientGroup.minerals),
  magnesium('magnesium', 'mg', NutrientGroup.minerals),
  potassium('potassium', 'mg', NutrientGroup.minerals),
  zinc('zinc', 'mg', NutrientGroup.minerals),
  selenium('selenium', 'µg', NutrientGroup.minerals),
  iodine('iodine', 'µg', NutrientGroup.minerals),
  phosphorus('phosphorus', 'mg', NutrientGroup.minerals);

  const Nutrient(this.key, this.unit, this.group);

  /// Stabiler Schlüssel im Exportformat.
  final String key;

  /// Kanonische Einheit.
  final String unit;

  final NutrientGroup group;

  static final Map<String, Nutrient> _byKey = <String, Nutrient>{
    for (final n in Nutrient.values) n.key: n,
  };

  static Nutrient? fromKey(String key) => _byKey[key];

  /// Nährstoffe einer Gruppe in Anzeigereihenfolge.
  static List<Nutrient> ofGroup(NutrientGroup group) =>
      Nutrient.values.where((n) => n.group == group).toList(growable: false);

  /// Die vier Nährstoffe der Kurzübersicht (Kalorien und Makronährstoffe).
  static const List<Nutrient> headline = <Nutrient>[
    Nutrient.energyKcal,
    Nutrient.protein,
    Nutrient.carbohydrates,
    Nutrient.fat,
  ];
}

/// Nährstoffmenge: kanonischer Nährstoff → Wert in seiner Einheit.
///
/// Ein fehlender Eintrag bedeutet „unbekannt“, nicht „null“. Summen führen
/// deshalb zusätzlich eine Abdeckung ([NutrientCoverage]).
typedef NutrientMap = Map<Nutrient, double>;

extension NutrientMapX on NutrientMap {
  /// Wert oder 0, wenn unbekannt.
  double valueOf(Nutrient nutrient) => this[nutrient] ?? 0;

  /// `true`, wenn für [nutrient] ein Wert vorliegt.
  bool knows(Nutrient nutrient) => containsKey(nutrient);

  /// Neue Map mit allen Werten multipliziert mit [factor].
  NutrientMap scaled(double factor) => <Nutrient, double>{
        for (final entry in entries) entry.key: roundNutrient(entry.value * factor),
      };

  /// Addiert [other] (skaliert mit [factor]) zu einer neuen Map.
  NutrientMap plus(NutrientMap other, {double factor = 1}) {
    final result = <Nutrient, double>{...this};
    for (final entry in other.entries) {
      final next = (result[entry.key] ?? 0) + entry.value * factor;
      result[entry.key] = roundNutrient(next);
    }
    return result;
  }

  /// Fügt die Werte von [other] zu dieser Map hinzu.
  void addInPlace(NutrientMap other, {double factor = 1}) {
    for (final entry in other.entries) {
      this[entry.key] = roundNutrient((this[entry.key] ?? 0) + entry.value * factor);
    }
  }

  /// Schlüssel-Wert-Darstellung für das Exportformat.
  Map<String, double> toJson() => <String, double>{
        for (final entry in entries) entry.key.key: entry.value,
      };

  /// Liest eine Schlüssel-Wert-Darstellung. Unbekannte Schlüssel werden
  /// verworfen, ungültige Werte ignoriert.
  static NutrientMap fromJson(Object? json) {
    final result = <Nutrient, double>{};
    final map = readMap(json);
    if (map == null) return result;
    for (final entry in map.entries) {
      final nutrient = Nutrient.fromKey(entry.key);
      if (nutrient == null) continue;
      final value = readDouble(entry.value);
      if (value == null || value < 0) continue;
      result[nutrient] = roundNutrient(value);
    }
    return result;
  }

  /// Map mit allen 31 Nährstoffen; unbekannte Werte sind `null`.
  Map<String, double?> toJsonComplete() => <String, double?>{
        for (final nutrient in Nutrient.values) nutrient.key: this[nutrient],
      };
}

/// Rundet Nährstoffwerte auf sechs Nachkommastellen (vermeidet
/// Gleitkomma-Artefakte in Exporten und Summen).
double roundNutrient(double value) => roundTo(value, 6);

/// Wie viele Datensätze zu einem Nährstoff beigetragen haben.
class NutrientCoverage {
  NutrientCoverage({Map<Nutrient, int>? known, this.total = 0})
      : known = known ?? <Nutrient, int>{};

  final Map<Nutrient, int> known;
  final int total;

  int knownFor(Nutrient nutrient) => known[nutrient] ?? 0;

  int unknownFor(Nutrient nutrient) => total - knownFor(nutrient);

  /// `true`, wenn mindestens ein Datensatz einen Wert beigetragen hat.
  bool hasAny(Nutrient nutrient) => knownFor(nutrient) > 0;

  /// `true`, wenn Werte fehlen (Summe ist unvollständig).
  bool isIncomplete(Nutrient nutrient) => unknownFor(nutrient) > 0;

  void record(NutrientMap map) {
    for (final nutrient in map.keys) {
      known[nutrient] = (known[nutrient] ?? 0) + 1;
    }
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'entries': total,
        'known': <String, int>{
          for (final nutrient in Nutrient.values)
            if (knownFor(nutrient) > 0) nutrient.key: knownFor(nutrient),
        },
      };
}
