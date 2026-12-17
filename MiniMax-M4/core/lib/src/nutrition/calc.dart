/// Berechnung von Nährwerten für Einträge, Tage und Verläufe.
library;

import '../model/diary.dart';
import '../model/food.dart';
import '../model/hydration.dart';
import '../model/nutrients.dart';
import '../model/settings.dart';
import '../util/dates.dart';
import '../util/json.dart';

/// Ergebnis der Nährwertberechnung eines Eintrags.
class EntryNutrients {
  const EntryNutrients(this.values, {this.approximate = false});

  final NutrientMap values;

  /// `true`, wenn eine Bezugsgröße über eine angenäherte Dichte umgerechnet
  /// wurde (1 g ≈ 1 ml).
  final bool approximate;

  bool get isEmpty => values.isEmpty;
}

/// Berechnet die absoluten Nährwerte eines Verzehreintrags.
///
/// Regeln (in dieser Reihenfolge):
///
/// - **g**: `per100g`; sonst `per100ml` (Näherung); sonst `perPortion`
///   über `portionGrams` (Näherung).
/// - **ml**: `per100ml`; sonst `per100g` (Näherung); sonst `perPortion`
///   über `portionMilliliters` (Näherung).
/// - **Portion**: `perPortion`; sonst aus `per100g`/`per100ml` und der
///   Portionsgröße.
///
/// Liegt keine passende Bezugsgröße vor, ist das Ergebnis leer; die Werte
/// gelten dann als unbekannt, nicht als null.
EntryNutrients computeEntryNutrients({
  required FoodItem food,
  required double quantity,
  required QuantityUnit unit,
}) {
  if (quantity <= 0 || !quantity.isFinite) {
    return const EntryNutrients(<Nutrient, double>{});
  }
  final per100g = _usable(food.per100g);
  final per100ml = _usable(food.per100ml);
  final perPortion = _usable(food.perPortion);
  final portionGrams = food.portionGrams;
  final portionMl = food.portionMilliliters;

  switch (unit) {
    case QuantityUnit.g:
      if (per100g != null) {
        return EntryNutrients(per100g.scaled(quantity / 100));
      }
      if (per100ml != null) {
        return EntryNutrients(per100ml.scaled(quantity / 100), approximate: true);
      }
      if (perPortion != null && portionGrams != null && portionGrams > 0) {
        return EntryNutrients(
          perPortion.scaled(quantity / portionGrams),
          approximate: true,
        );
      }
    case QuantityUnit.ml:
      if (per100ml != null) {
        return EntryNutrients(per100ml.scaled(quantity / 100));
      }
      if (per100g != null) {
        return EntryNutrients(per100g.scaled(quantity / 100), approximate: true);
      }
      if (perPortion != null && portionMl != null && portionMl > 0) {
        return EntryNutrients(
          perPortion.scaled(quantity / portionMl),
          approximate: true,
        );
      }
    case QuantityUnit.portion:
      if (perPortion != null) {
        return EntryNutrients(perPortion.scaled(quantity));
      }
      if (per100g != null && portionGrams != null && portionGrams > 0) {
        return EntryNutrients(per100g.scaled(quantity * portionGrams / 100));
      }
      if (per100ml != null && portionMl != null && portionMl > 0) {
        return EntryNutrients(per100ml.scaled(quantity * portionMl / 100));
      }
      if (per100g != null && portionMl != null && portionMl > 0) {
        return EntryNutrients(
          per100g.scaled(quantity * portionMl / 100),
          approximate: true,
        );
      }
      if (per100ml != null && portionGrams != null && portionGrams > 0) {
        return EntryNutrients(
          per100ml.scaled(quantity * portionGrams / 100),
          approximate: true,
        );
      }
  }
  return const EntryNutrients(<Nutrient, double>{});
}

NutrientMap? _usable(NutrientMap? map) => (map == null || map.isEmpty) ? null : map;

/// Ein Punkt eines Verlaufs.
class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.value,
    required this.knownEntries,
    required this.totalEntries,
  });

  final LocalDate date;

  /// Wert oder `null`, wenn für den Tag keine Daten vorliegen.
  final double? value;

  final int knownEntries;
  final int totalEntries;

  Map<String, Object?> toJson() => <String, Object?>{
        'date': date.toIso(),
        'value': value,
        'known_entries': knownEntries,
        'total_entries': totalEntries,
      };
}

/// Ernährungsangaben eines Tages – Grundlage für Tagesansicht und
/// `nutrition.day`.
class DayNutrition {
  const DayNutrition({
    required this.date,
    required this.entries,
    required this.byMeal,
    required this.totals,
    required this.coverage,
    required this.water,
    required this.caffeine,
    required this.goals,
  });

  final LocalDate date;
  final List<DiaryEntry> entries;
  final Map<MealType, List<DiaryEntry>> byMeal;

  /// Summe der bekannten Werte.
  final NutrientMap totals;

  /// Wie viele Einträge zu welchem Nährstoff beigetragen haben.
  final NutrientCoverage coverage;

  final List<WaterLog> water;
  final List<CaffeineLog> caffeine;
  final Goals goals;

  double get waterMl => water.fold(0, (sum, log) => sum + log.amountMl);

  double get caffeineFromFoodMg =>
      entries.fold(0, (sum, entry) => sum + entry.nutrients.valueOf(Nutrient.caffeine));

  double get caffeineExtraMg => caffeine.fold(0, (sum, log) => sum + log.amountMg);

  double get caffeineTotalMg => caffeineFromFoodMg + caffeineExtraMg;

  /// Anteil eines Ziels (0..n) oder `null`, wenn kein Ziel gesetzt ist.
  double? goalProgress(Nutrient nutrient) {
    final goal = goals.forNutrient(nutrient);
    if (goal == null || goal <= 0) return null;
    return roundTo(totals.valueOf(nutrient) / goal, 4);
  }

  double? get waterGoalProgress {
    final goal = goals.waterMl;
    if (goal == null || goal <= 0) return null;
    return roundTo(waterMl / goal, 4);
  }

  /// JSON-Darstellung für `nutrition.day`.
  Map<String, Object?> toJson() => <String, Object?>{
        'date': date.toIso(),
        'summary': <String, Object?>{
          'energy_kcal': totals.valueOf(Nutrient.energyKcal),
          'protein_g': totals.valueOf(Nutrient.protein),
          'carbohydrates_g': totals.valueOf(Nutrient.carbohydrates),
          'fat_g': totals.valueOf(Nutrient.fat),
          'water_ml': roundTo(waterMl, 3),
          'caffeine_mg': roundTo(caffeineTotalMg, 3),
          'entries': entries.length,
          'water_logs': water.length,
          'caffeine_logs': caffeine.length,
        },
        'entries': entries.map(_entryJson).toList(growable: false),
        'meals': <String, Object?>{
          for (final meal in MealType.ordered)
            meal.key: <String, Object?>{
              'entries': (byMeal[meal] ?? const <DiaryEntry>[]).length,
              'nutrients': _mealTotals(byMeal[meal] ?? const <DiaryEntry>[])
                  .toJsonComplete(),
            },
        },
        'totals': <String, Object?>{
          'nutrients': totals.toJsonComplete(),
          'coverage': coverage.toJson(),
          'water_ml': roundTo(waterMl, 3),
          'caffeine_mg': <String, Object?>{
            'from_food': roundTo(caffeineFromFoodMg, 3),
            'extra': roundTo(caffeineExtraMg, 3),
            'total': roundTo(caffeineTotalMg, 3),
          },
        },
        'water': water
            .map((log) => <String, Object?>{
                  'id': log.id,
                  'time': log.time,
                  'amount_ml': log.amountMl,
                  'note': log.note,
                })
            .toList(growable: false),
        'caffeine': caffeine
            .map((log) => <String, Object?>{
                  'id': log.id,
                  'time': log.time,
                  'amount_mg': log.amountMg,
                  'label': log.label,
                  'note': log.note,
                })
            .toList(growable: false),
        'goals': goals.toJson(),
        'goal_progress': <String, Object?>{
          'water_ml': waterGoalProgress,
          for (final nutrient in Nutrient.headline) nutrient.key: goalProgress(nutrient),
        },
        'units': <String, String>{
          for (final nutrient in Nutrient.values) nutrient.key: nutrient.unit,
        },
      };

  static Map<String, Object?> _entryJson(DiaryEntry entry) => <String, Object?>{
        'id': entry.id,
        'food_id': entry.foodId,
        'food_name': entry.foodName,
        'brand': entry.brand,
        'meal': entry.meal.key,
        'quantity': entry.quantity,
        'unit': entry.unit.key,
        'date': entry.date.toIso(),
        'time': entry.time,
        'approximate': entry.approximate,
        'note': entry.note,
        'nutrients': entry.nutrients.toJson(),
      };

  static NutrientMap _mealTotals(List<DiaryEntry> entries) {
    final result = <Nutrient, double>{};
    for (final entry in entries) {
      result.addInPlace(entry.nutrients);
    }
    return result;
  }
}

/// Führt die Einträge eines Tages zusammen.
DayNutrition buildDayNutrition({
  required LocalDate date,
  required List<DiaryEntry> entries,
  required List<WaterLog> water,
  required List<CaffeineLog> caffeine,
  required Goals goals,
}) {
  final byMeal = <MealType, List<DiaryEntry>>{
    for (final meal in MealType.ordered) meal: <DiaryEntry>[],
  };
  final totals = <Nutrient, double>{};
  final coverage = NutrientCoverage(total: entries.length);
  for (final entry in entries) {
    byMeal[entry.meal]!.add(entry);
    totals.addInPlace(entry.nutrients);
    coverage.record(entry.nutrients);
  }
  return DayNutrition(
    date: date,
    entries: entries,
    byMeal: byMeal,
    totals: totals,
    coverage: coverage,
    water: water,
    caffeine: caffeine,
    goals: goals,
  );
}
