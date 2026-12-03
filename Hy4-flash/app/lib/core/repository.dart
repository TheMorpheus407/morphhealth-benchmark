import 'cycle.dart';
import 'food_api.dart';
import 'model.dart';
import 'nutrients.dart';
import 'store.dart';

class DaySummary {
  final String date;
  final Map<String, double> totals;
  final double waterMl;
  final double caffeineMg;
  final List<Map<String, Object?>> entries;
  final Map<String, Map<String, Object?>> meals;
  final Map<String, Object?> goals;
  final Map<String, Object?> progress;

  const DaySummary({
    required this.date,
    required this.totals,
    required this.waterMl,
    required this.caffeineMg,
    required this.entries,
    required this.meals,
    required this.goals,
    required this.progress,
  });

  Map<String, Object?> toJson() => {
        'date': date,
        'totals': nutrientsToJson(totals),
        'water_ml': waterMl,
        'caffeine_mg': caffeineMg,
        'goals': goals,
        'goal_progress': progress,
        'meals': meals,
        'entries': entries,
        'entry_count': entries.length +
            (meals['_water']?['entries'] as List? ?? []).length,
      };
}

Map<String, double> consumedNutrients(
  ConsumptionEntry entry,
  FoodItem? food,
) {
  if (food == null) return normalizeNutrients(<String, double>{});
  final factor = switch (entry.unit) {
    'serving' => entry.amount * (food.servingGrams <= 0 ? 100 : food.servingGrams) / 100,
    'ml' => entry.amount / 100,
    _ => entry.amount / 100,
  };
  return scaleNutrients(food.per100g, factor);
}

class HealthRepository {
  final DataStore store;
  HealthData data = HealthData.empty();
  final Map<String, List<int>> _dayIndex = {};
  final Map<String, int> _foodIndex = {};

  HealthRepository(this.store);

  Future<void> load() async {
    data = await store.load();
    _rebuildIndexes();
  }

  Future<void> persist() async {
    await store.save(data);
  }

  void _rebuildIndexes() {
    _dayIndex.clear();
    _foodIndex.clear();
    for (var i = 0; i < data.foods.length; i++) {
      _foodIndex[data.foods[i].id] = i;
    }
    void index(String day, int position) {
      _dayIndex.putIfAbsent(day, () => <int>[]).add(position);
    }

    for (var i = 0; i < data.consumptions.length; i++) {
      index(dayOf(data.consumptions[i].at), i);
    }
  }

  AppSettings get settings => data.settings;

  Future<void> updateSettings(AppSettings settings) async {
    data.settings = settings;
    await persist();
  }

  FoodItem? foodById(String id) {
    final index = _foodIndex[id];
    return index == null ? null : data.foods[index];
  }

  Future<FoodItem> addFood(FoodItem food) async {
    data.foods.add(food);
    _foodIndex[food.id] = data.foods.length - 1;
    await persist();
    return food;
  }

  Future<void> updateFood(FoodItem food) async {
    final index = _foodIndex[food.id];
    if (index == null) return;
    data.foods[index] = food;
    await persist();
  }

  Future<void> deleteFood(String id) async {
    final index = _foodIndex.remove(id);
    if (index == null) return;
    data.foods.removeAt(index);
    for (final entry in data.consumptions.where((e) => e.foodId == id)) {
      data.consumptions.removeWhere((e) => e.id == entry.id);
    }
    _rebuildIndexes();
    await persist();
  }

  Future<void> toggleFavorite(String id) async {
    final food = foodById(id);
    if (food == null) return;
    await updateFood(food.copyWith(favorite: !food.favorite));
  }

  Future<ConsumptionEntry> addConsumption(ConsumptionEntry entry) async {
    data.consumptions.add(entry);
    _dayIndex.putIfAbsent(dayOf(entry.at), () => <int>[]).add(
        data.consumptions.length - 1);
    await persist();
    return entry;
  }

  Future<void> updateConsumption(ConsumptionEntry entry) async {
    final index = data.consumptions.indexWhere((e) => e.id == entry.id);
    if (index < 0) return;
    data.consumptions[index] = entry;
    _rebuildIndexes();
    await persist();
  }

  Future<void> deleteConsumption(String id) async {
    data.consumptions.removeWhere((e) => e.id == id);
    _rebuildIndexes();
    await persist();
  }

  Future<WaterEntry> addWater(WaterEntry entry) async {
    data.water.add(entry);
    await persist();
    return entry;
  }

  Future<void> deleteWater(String id) async {
    data.water.removeWhere((e) => e.id == id);
    await persist();
  }

  Future<CaffeineEntry> addCaffeine(CaffeineEntry entry) async {
    data.caffeine.add(entry);
    await persist();
    return entry;
  }

  Future<void> deleteCaffeine(String id) async {
    data.caffeine.removeWhere((e) => e.id == id);
    await persist();
  }

  Future<PeriodEntry> addPeriod(PeriodEntry period) async {
    data.periods.add(period);
    await persist();
    return period;
  }

  Future<void> updatePeriod(PeriodEntry period) async {
    final index = data.periods.indexWhere((p) => p.id == period.id);
    if (index >= 0) data.periods[index] = period;
    await persist();
  }

  Future<void> deletePeriod(String id) async {
    data.periods.removeWhere((p) => p.id == id);
    await persist();
  }

  Future<WeightEntry> addWeight(WeightEntry entry) async {
    data.weights.add(entry);
    await persist();
    return entry;
  }

  Future<void> updateWeight(WeightEntry entry) async {
    final index = data.weights.indexWhere((e) => e.id == entry.id);
    if (index >= 0) data.weights[index] = entry;
    await persist();
  }

  Future<void> deleteWeight(String id) async {
    data.weights.removeWhere((e) => e.id == id);
    await persist();
  }

  Future<SymptomEntry> addSymptom(SymptomEntry entry) async {
    data.symptoms.add(entry);
    await persist();
    return entry;
  }

  Future<void> updateSymptom(SymptomEntry entry) async {
    final index = data.symptoms.indexWhere((e) => e.id == entry.id);
    if (index >= 0) data.symptoms[index] = entry;
    await persist();
  }

  Future<void> deleteSymptom(String id) async {
    data.symptoms.removeWhere((e) => e.id == id);
    await persist();
  }

  DaySummary daySummary(String date) {
    final totals = normalizeNutrients(<String, double>{});
    final entries = <Map<String, Object?>>[];
    final meals = <String, Map<String, Object?>>{};
    for (final meal in const ['breakfast', 'lunch', 'dinner', 'snack']) {
      meals[meal] = {
        'totals': nutrientsToJson(normalizeNutrients(<String, double>{})),
        'entries': <Map<String, Object?>>[],
      };
    }
    for (final index in _dayIndex[date] ?? const <int>[]) {
      final consumption = data.consumptions[index];
      final food = foodById(consumption.foodId);
      final nutrients = consumedNutrients(consumption, food);
      addNutrients(totals, nutrients);
      final record = <String, Object?>{
        'id': consumption.id,
        'food_id': consumption.foodId,
        'name': food?.name ?? 'Unbekanntes Lebensmittel',
        'brand': food?.brand ?? '',
        'amount': consumption.amount,
        'unit': consumption.unit,
        'meal': consumption.meal,
        'at': consumption.at,
        'nutrients': nutrientsToJson(nutrients),
      };
      entries.add(record);
      final meal = meals.putIfAbsent(consumption.meal, () => {
            'totals': nutrientsToJson(normalizeNutrients(<String, double>{})),
            'entries': <Map<String, Object?>>[],
          });
      (meal['entries'] as List).add(record);
      final mealTotals = nutrientsFromJson(meal['totals'] as Map<String, Object?>);
      addNutrients(mealTotals, nutrients);
      meal['totals'] = nutrientsToJson(mealTotals);
    }
    final water = data.water
        .where((e) => dayOf(e.at) == date)
        .fold<double>(0, (sum, e) => sum + e.amountMl);
    final caffeineDrinks = data.caffeine
        .where((e) => dayOf(e.at) == date)
        .fold<double>(0, (sum, e) => sum + e.amountMg);
    final settings = data.settings;
    final goals = <String, Object?>{
      'water_ml': settings.goalWaterMl,
      'kcal': settings.goalKcal,
      'protein_g': settings.goalProteinG,
      'carbs_g': settings.goalCarbsG,
      'fat_g': settings.goalFatG,
    };
    double progress(double value, double goal) =>
        goal <= 0 ? 0 : (value / goal * 100).round() / 100;
    return DaySummary(
      date: date,
      totals: totals,
      waterMl: water,
      caffeineMg: caffeineDrinks + (totals['caffeine_mg'] ?? 0),
      entries: entries,
      meals: meals,
      goals: goals,
      progress: {
        'water_ml': progress(water, settings.goalWaterMl),
        'kcal': progress(totals['kcal'] ?? 0, settings.goalKcal),
        'protein_g': progress(totals['protein_g'] ?? 0, settings.goalProteinG),
        'carbs_g': progress(totals['carbs_g'] ?? 0, settings.goalCarbsG),
        'fat_g': progress(totals['fat_g'] ?? 0, settings.goalFatG),
      },
    );
  }

  List<Map<String, Object?>> searchHistory({
    String? from,
    String? to,
    String? section,
    String query = '',
    int limit = 500,
  }) {
    final results = <Map<String, Object?>>[];
    final lowerQuery = query.trim().toLowerCase();
    void add({
      required String id,
      required String sectionName,
      required String date,
      required String title,
      required String subtitle,
      String searchText = '',
    }) {
      final haystack = '$title $subtitle $searchText'.toLowerCase();
      if (lowerQuery.isNotEmpty && !haystack.contains(lowerQuery)) return;
      if (from != null && date.compareTo(from) < 0) return;
      if (to != null && date.compareTo(to) > 0) return;
      if (section != null && section != 'all' && section != sectionName) return;
      results.add({
        'id': id,
        'section': sectionName,
        'date': date,
        'title': title,
        'subtitle': subtitle,
        'search_text': searchText,
      });
    }

    for (final entry in data.consumptions) {
      final food = foodById(entry.foodId);
      add(
        id: entry.id,
        sectionName: 'nutrition',
        date: dayOf(entry.at),
        title: food?.name ?? 'Lebensmittel',
        subtitle: '${entry.amount.toStringAsFixed(0)} ${entry.unit} · ${entry.meal}',
        searchText: '${food?.brand ?? ''} ${entry.at}',
      );
    }
    for (final entry in data.water) {
      add(
        id: entry.id,
        sectionName: 'nutrition',
        date: dayOf(entry.at),
        title: 'Wasser',
        subtitle: '${entry.amountMl.toStringAsFixed(0)} ml',
        searchText: entry.at,
      );
    }
    for (final entry in data.caffeine) {
      add(
        id: entry.id,
        sectionName: 'nutrition',
        date: dayOf(entry.at),
        title: 'Koffein',
        subtitle: '${entry.amountMg.toStringAsFixed(0)} mg',
        searchText: '${entry.note} ${entry.at}',
      );
    }
    for (final entry in data.periods) {
      add(
        id: entry.id,
        sectionName: 'cycle',
        date: entry.start,
        title: 'Periode',
        subtitle: '${entry.start}${entry.end == null ? '' : ' – ${entry.end}'} · ${entry.flow}',
        searchText: entry.note,
      );
    }
    for (final entry in data.weights) {
      add(
        id: entry.id,
        sectionName: 'weight',
        date: entry.date,
        title: 'Gewicht',
        subtitle: '${entry.kg.toStringAsFixed(1)} kg',
        searchText: entry.note,
      );
    }
    for (final entry in data.symptoms) {
      add(
        id: entry.id,
        sectionName: 'symptoms',
        date: dayOf(entry.at),
        title: entry.name,
        subtitle: 'Intensität ${entry.intensity}/10',
        searchText: '${entry.note} ${entry.at}',
      );
    }
    results.sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    return results.length > limit ? results.sublist(0, limit) : results;
  }

  List<Map<String, Object?>> trend(String key, int days, String endDate) {
    final result = <Map<String, Object?>>[];
    final end = parseDay(endDate);
    for (var i = days - 1; i >= 0; i--) {
      final day = dateKey(end.subtract(Duration(days: i)));
      final summary = daySummary(day);
      final value = key == 'water_ml'
          ? summary.waterMl
          : (key == 'caffeine_mg'
              ? summary.caffeineMg
              : (summary.totals[key] ?? 0));
      result.add({'date': day, 'value': value});
    }
    return result;
  }

  Future<Map<String, Object?>> importDocument(Map<String, Object?> document) async {
    final incoming = HealthData.fromJson(document);
    final counts = <String, Object?>{
      'foods': incoming.foods.length,
      'consumptions': incoming.consumptions.length,
      'water': incoming.water.length,
      'caffeine': incoming.caffeine.length,
      'periods': incoming.periods.length,
      'weights': incoming.weights.length,
      'symptoms': incoming.symptoms.length,
    };
    data = incoming;
    await persist();
    _rebuildIndexes();
    return {
      'ok': true,
      'replaced': true,
      'counts': counts,
      'entry_count': incoming.entryCount,
    };
  }

  Map<String, Object?> exportDocument() => data.toJson();

  Future<void> wipe() async {
    data = HealthData.empty(settings: data.settings);
    await store.wipe();
    await persist();
    _rebuildIndexes();
  }

  OffProduct? lastProduct;
}
