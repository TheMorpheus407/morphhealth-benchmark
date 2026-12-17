import '../models/food_item.dart';
import '../models/hydration_entry.dart';
import '../models/id_generator.dart';
import '../models/local_date.dart';
import '../models/meal_entry.dart';
import '../models/nutrients.dart';
import '../models/nutrition_goals.dart';
import '../storage/health_repository.dart';

class DailyNutritionSummary {
  const DailyNutritionSummary({
    required this.date,
    required this.totals,
    required this.recordedNutrients,
    required this.caffeineFromFoodMg,
    required this.caffeineAddedMg,
    required this.waterMl,
    required this.meals,
    required this.waters,
    required this.caffeines,
    required this.goals,
  });

  final LocalDate date;

  /// All 31 nutrients summed for the day. `caffeine_mg` includes both
  /// meal-derived caffeine and standalone caffeine logs.
  final NutrientProfile totals;

  /// Keys that appeared on at least one logged entry for this day.
  final Set<NutrientKey> recordedNutrients;
  final double caffeineFromFoodMg;
  final double caffeineAddedMg;
  final int waterMl;
  final List<MealEntry> meals;
  final List<WaterEntry> waters;
  final List<CaffeineEntry> caffeines;
  final NutritionGoals goals;

  double get totalCaffeineMg => totals.caffeineMg;

  List<MealEntry> mealsForType(MealType type) =>
      meals.where((m) => m.mealType == type).toList();

  NutrientProfile totalsForMealType(MealType type) => NutrientProfile.sum(
        meals.where((m) => m.mealType == type).map((m) => m.computedNutrients),
      );

  Map<String, dynamic> toJson() {
    final byMeal = <String, dynamic>{};
    for (final type in MealType.values) {
      final list = mealsForType(type);
      final mealTotals = totalsForMealType(type);
      byMeal[type.jsonValue] = {
        'entry_count': list.length,
        'calories_kcal': mealTotals.caloriesKcal,
        'protein_g': mealTotals.proteinG,
        'carbs_g': mealTotals.carbsG,
        'fat_g': mealTotals.fatG,
      };
    }

    final goalProgress = <String, dynamic>{};
    if (goals.waterMl != null) {
      goalProgress['water_ml'] = {
        'actual': waterMl,
        'goal': goals.waterMl,
        'ratio': _round4(waterMl / goals.waterMl!),
      };
    }
    if (goals.caloriesKcal != null) {
      goalProgress['calories_kcal'] = {
        'actual': totals.caloriesKcal,
        'goal': goals.caloriesKcal,
        'ratio': _round4(totals.caloriesKcal / goals.caloriesKcal!),
      };
    }
    if (goals.proteinG != null) {
      goalProgress['protein_g'] = {
        'actual': totals.proteinG,
        'goal': goals.proteinG,
        'ratio': _round4(totals.proteinG / goals.proteinG!),
      };
    }
    if (goals.carbsG != null) {
      goalProgress['carbs_g'] = {
        'actual': totals.carbsG,
        'goal': goals.carbsG,
        'ratio': _round4(totals.carbsG / goals.carbsG!),
      };
    }
    if (goals.fatG != null) {
      goalProgress['fat_g'] = {
        'actual': totals.fatG,
        'goal': goals.fatG,
        'ratio': _round4(totals.fatG / goals.fatG!),
      };
    }

    return {
      'date': date.toIsoString(),
      'water_ml': waterMl,
      'caffeine_from_food_mg': _round4(caffeineFromFoodMg),
      'caffeine_added_mg': _round4(caffeineAddedMg),
      'caffeine_total_mg': _round4(totalCaffeineMg),
      'nutrients': totals.toFullJson(),
      'recorded_nutrients': NutrientKey.values
          .where(recordedNutrients.contains)
          .map((k) => k.jsonKey)
          .toList(),
      'by_meal_type': byMeal,
      'meal_entries': meals.map((m) {
        final computed = m.computedNutrients;
        return {
          ...m.toJson(),
          'computed_nutrients': computed.toJson(),
        };
      }).toList(),
      'water_entries': waters.map((w) => w.toJson()).toList(),
      'caffeine_entries': caffeines.map((c) => c.toJson()).toList(),
      'goals': goals.toJson(),
      'goal_progress': goalProgress,
    };
  }

  static double _round4(double v) => (v * 10000).roundToDouble() / 10000;
}

class DailySeriesPoint {
  const DailySeriesPoint({
    required this.date,
    required this.value,
    required this.hasData,
  });

  final LocalDate date;
  final double value;
  final bool hasData;
}

class NutritionTrendSeries {
  const NutritionTrendSeries({
    required this.metricId,
    required this.unit,
    required this.points,
  });

  final String metricId;
  final String unit;
  final List<DailySeriesPoint> points;

  double get average {
    if (points.isEmpty) return 0;
    final sum = points.fold<double>(0, (acc, p) => acc + p.value);
    return sum / points.length;
  }

  double get activeDaysAverage {
    final active = points.where((p) => p.hasData).toList();
    if (active.isEmpty) return 0;
    final sum = active.fold<double>(0, (acc, p) => acc + p.value);
    return sum / active.length;
  }

  double get maxValue {
    if (points.isEmpty) return 0;
    var best = points.first.value;
    for (final p in points) {
      if (p.value > best) best = p.value;
    }
    return best;
  }

  double get total => points.fold<double>(0, (acc, p) => acc + p.value);
}

/// Core nutrition domain service (P03, P06, P10).
class NutritionService {
  const NutritionService(this.repository);

  final HealthRepository repository;

  static const String waterMetricId = 'water_ml';

  DailyNutritionSummary summarizeDay(LocalDate date) {
    final meals = repository.mealsForDate(date);
    final waters = repository.watersForDate(date);
    final caffeines = repository.caffeinesForDate(date);

    final recorded = <NutrientKey>{};
    final mealProfiles = <NutrientProfile>[];
    for (final meal in meals) {
      final computed = meal.computedNutrients;
      mealProfiles.add(computed);
      recorded.addAll(computed.values.keys);
    }

    var summed = NutrientProfile.sum(mealProfiles);
    final caffeineFromFood = summed.caffeineMg;
    final caffeineAdded =
        caffeines.fold<double>(0.0, (acc, c) => acc + c.amountMg);

    if (caffeines.isNotEmpty) {
      recorded.add(NutrientKey.caffeineMg);
      summed = summed.withValue(
        NutrientKey.caffeineMg,
        ((caffeineFromFood + caffeineAdded) * 10000).roundToDouble() / 10000,
      );
    }

    final waterMl = waters.fold<int>(0, (acc, w) => acc + w.amountMl);

    return DailyNutritionSummary(
      date: date,
      totals: summed,
      recordedNutrients: recorded,
      caffeineFromFoodMg: caffeineFromFood,
      caffeineAddedMg: caffeineAdded,
      waterMl: waterMl,
      meals: meals,
      waters: waters,
      caffeines: caffeines,
      goals: repository.nutritionGoals,
    );
  }

  /// Computes a 7-day or 28-day daily trend series ending at [endDate]
  /// for either [waterMetricId] or any of the 31 [NutrientKey] metrics.
  NutritionTrendSeries buildTrend({
    required LocalDate endDate,
    required int days,
    NutrientKey? nutrient,
    bool isWater = false,
  }) {
    final startDate = endDate.subtractDays(days - 1);
    final points = <DailySeriesPoint>[];

    for (var i = 0; i < days; i++) {
      final d = startDate.addDays(i);
      final day = summarizeDay(d);
      if (isWater) {
        points.add(
          DailySeriesPoint(
            date: d,
            value: day.waterMl.toDouble(),
            hasData: day.waters.isNotEmpty,
          ),
        );
      } else {
        final key = nutrient ?? NutrientKey.caloriesKcal;
        points.add(
          DailySeriesPoint(
            date: d,
            value: day.totals.getOrZero(key),
            hasData: day.recordedNutrients.contains(key),
          ),
        );
      }
    }

    if (isWater) {
      return NutritionTrendSeries(
        metricId: waterMetricId,
        unit: 'ml',
        points: points,
      );
    }
    final key = nutrient ?? NutrientKey.caloriesKcal;
    return NutritionTrendSeries(
      metricId: key.jsonKey,
      unit: key.unit,
      points: points,
    );
  }

  MealEntry buildRelogEntry(
    MealEntry source, {
    required LocalDate targetDate,
    required String timestamp,
    MealType? mealType,
  }) {
    return source.copyWith(
      id: IdGenerator.nextId('meal'),
      localDate: targetDate,
      timestamp: timestamp,
      mealType: mealType ?? source.mealType,
    );
  }

  /// Ensures an Open Food Facts food item can be toggled as favorite in local
  /// storage without losing custom edits.
  FoodItem toggleFavoriteCopy(FoodItem item, String nowIso) {
    return item.copyWith(
      isFavorite: !item.isFavorite,
      updatedAt: nowIso,
    );
  }
}
