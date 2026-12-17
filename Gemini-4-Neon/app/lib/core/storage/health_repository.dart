import '../clock/clock.dart';
import '../models/food_item.dart';
import '../models/health_document.dart';
import '../models/hydration_entry.dart';
import '../models/local_date.dart';
import '../models/meal_entry.dart';
import '../models/nutrition_goals.dart';
import '../models/period_record.dart';
import '../models/symptom_entry.dart';
import '../models/user_preferences.dart';
import '../models/weight_entry.dart';
import 'encrypted_vault_store.dart';

/// Indexed, encrypted single-user health repository shared by the Flutter app
/// and the `./mh` maintenance CLI (P06, P07, P10).
///
/// Designed for sub-millisecond single-day queries and fast cross-domain
/// search over 10,000+ diary entries.
class HealthRepository {
  HealthRepository._({
    required this.store,
    required this.clock,
  });

  final EncryptedVaultStore store;
  final AppClock clock;

  UserPreferences _preferences = UserPreferences.defaults();
  NutritionGoals _nutritionGoals = NutritionGoals.empty();

  final Map<String, FoodItem> _foods = {};
  final Map<String, MealEntry> _meals = {};
  final Map<String, WaterEntry> _waters = {};
  final Map<String, CaffeineEntry> _caffeines = {};
  final Map<String, PeriodRecord> _periods = {};
  final Map<LocalDate, PeriodDayLog> _periodDayLogs = {};
  final Map<String, WeightEntry> _weights = {};
  final Map<String, SymptomEntry> _symptoms = {};

  // Date-keyed indices for O(1) day lookup and fast 7d/28d range queries.
  final Map<LocalDate, List<MealEntry>> _mealsByDate = {};
  final Map<LocalDate, List<WaterEntry>> _watersByDate = {};
  final Map<LocalDate, List<CaffeineEntry>> _caffeinesByDate = {};
  final Map<LocalDate, List<WeightEntry>> _weightsByDate = {};
  final Map<LocalDate, List<SymptomEntry>> _symptomsByDate = {};

  static Future<HealthRepository> open({
    required String dataDir,
    required List<int> masterKey,
    required AppClock clock,
  }) async {
    final store = await EncryptedVaultStore.open(
      dataDir: dataDir,
      masterKey: masterKey,
    );
    final repo = HealthRepository._(store: store, clock: clock);
    await repo._loadFromStore();
    return repo;
  }

  Future<void> _loadFromStore() async {
    final loaded = await store.load();
    _clearInMemory();
    if (loaded.snapshot != null) {
      _applyDocumentInMemory(loaded.snapshot!);
    }
    for (final mutation in loaded.walMutations) {
      _applyMutationInMemory(mutation);
    }
  }

  void _clearInMemory() {
    _preferences = UserPreferences.defaults();
    _nutritionGoals = NutritionGoals.empty();
    _foods.clear();
    _meals.clear();
    _waters.clear();
    _caffeines.clear();
    _periods.clear();
    _periodDayLogs.clear();
    _weights.clear();
    _symptoms.clear();
    _mealsByDate.clear();
    _watersByDate.clear();
    _caffeinesByDate.clear();
    _weightsByDate.clear();
    _symptomsByDate.clear();
  }

  void _applyDocumentInMemory(HealthDocument doc) {
    _clearInMemory();
    _preferences = doc.preferences;
    _nutritionGoals = doc.nutritionGoals;
    for (final f in doc.foods) {
      _foods[f.id] = f;
    }
    for (final m in doc.mealEntries) {
      _indexMeal(m);
    }
    for (final w in doc.waterEntries) {
      _indexWater(w);
    }
    for (final c in doc.caffeineEntries) {
      _indexCaffeine(c);
    }
    for (final p in doc.periodRecords) {
      _periods[p.id] = p;
    }
    for (final l in doc.periodDayLogs) {
      if (!l.isEmpty) {
        _periodDayLogs[l.date] = l;
      }
    }
    for (final w in doc.weightEntries) {
      _indexWeight(w);
    }
    for (final s in doc.symptomEntries) {
      _indexSymptom(s);
    }
  }

  void _indexMeal(MealEntry entry) {
    final prev = _meals[entry.id];
    if (prev != null) {
      _mealsByDate[prev.localDate]?.removeWhere((e) => e.id == prev.id);
      if (_mealsByDate[prev.localDate]?.isEmpty == true) {
        _mealsByDate.remove(prev.localDate);
      }
    }
    _meals[entry.id] = entry;
    (_mealsByDate[entry.localDate] ??= []).add(entry);
  }

  void _removeMealFromIndex(String id) {
    final prev = _meals.remove(id);
    if (prev != null) {
      _mealsByDate[prev.localDate]?.removeWhere((e) => e.id == id);
      if (_mealsByDate[prev.localDate]?.isEmpty == true) {
        _mealsByDate.remove(prev.localDate);
      }
    }
  }

  void _indexWater(WaterEntry entry) {
    final prev = _waters[entry.id];
    if (prev != null) {
      _watersByDate[prev.localDate]?.removeWhere((e) => e.id == prev.id);
      if (_watersByDate[prev.localDate]?.isEmpty == true) {
        _watersByDate.remove(prev.localDate);
      }
    }
    _waters[entry.id] = entry;
    (_watersByDate[entry.localDate] ??= []).add(entry);
  }

  void _removeWaterFromIndex(String id) {
    final prev = _waters.remove(id);
    if (prev != null) {
      _watersByDate[prev.localDate]?.removeWhere((e) => e.id == id);
      if (_watersByDate[prev.localDate]?.isEmpty == true) {
        _watersByDate.remove(prev.localDate);
      }
    }
  }

  void _indexCaffeine(CaffeineEntry entry) {
    final prev = _caffeines[entry.id];
    if (prev != null) {
      _caffeinesByDate[prev.localDate]?.removeWhere((e) => e.id == prev.id);
      if (_caffeinesByDate[prev.localDate]?.isEmpty == true) {
        _caffeinesByDate.remove(prev.localDate);
      }
    }
    _caffeines[entry.id] = entry;
    (_caffeinesByDate[entry.localDate] ??= []).add(entry);
  }

  void _removeCaffeineFromIndex(String id) {
    final prev = _caffeines.remove(id);
    if (prev != null) {
      _caffeinesByDate[prev.localDate]?.removeWhere((e) => e.id == id);
      if (_caffeinesByDate[prev.localDate]?.isEmpty == true) {
        _caffeinesByDate.remove(prev.localDate);
      }
    }
  }

  void _indexWeight(WeightEntry entry) {
    final prev = _weights[entry.id];
    if (prev != null) {
      _weightsByDate[prev.date]?.removeWhere((e) => e.id == prev.id);
      if (_weightsByDate[prev.date]?.isEmpty == true) {
        _weightsByDate.remove(prev.date);
      }
    }
    _weights[entry.id] = entry;
    (_weightsByDate[entry.date] ??= []).add(entry);
  }

  void _removeWeightFromIndex(String id) {
    final prev = _weights.remove(id);
    if (prev != null) {
      _weightsByDate[prev.date]?.removeWhere((e) => e.id == id);
      if (_weightsByDate[prev.date]?.isEmpty == true) {
        _weightsByDate.remove(prev.date);
      }
    }
  }

  void _indexSymptom(SymptomEntry entry) {
    final prev = _symptoms[entry.id];
    if (prev != null) {
      _symptomsByDate[prev.localDate]?.removeWhere((e) => e.id == prev.id);
      if (_symptomsByDate[prev.localDate]?.isEmpty == true) {
        _symptomsByDate.remove(prev.localDate);
      }
    }
    _symptoms[entry.id] = entry;
    (_symptomsByDate[entry.localDate] ??= []).add(entry);
  }

  void _removeSymptomFromIndex(String id) {
    final prev = _symptoms.remove(id);
    if (prev != null) {
      _symptomsByDate[prev.localDate]?.removeWhere((e) => e.id == id);
      if (_symptomsByDate[prev.localDate]?.isEmpty == true) {
        _symptomsByDate.remove(prev.localDate);
      }
    }
  }

  void _applyMutationInMemory(Map<String, dynamic> m) {
    final op = m['op'] as String?;
    switch (op) {
      case 'set_preferences':
        _preferences = UserPreferences.fromJson(
          m['value'] as Map<String, dynamic>,
        );
      case 'set_nutrition_goals':
        _nutritionGoals = NutritionGoals.fromJson(
          m['value'] as Map<String, dynamic>,
        );
      case 'upsert_food':
        final food = FoodItem.fromJson(m['value'] as Map<String, dynamic>);
        _foods[food.id] = food;
      case 'delete_food':
        _foods.remove(m['id'] as String);
      case 'upsert_meal':
        _indexMeal(MealEntry.fromJson(m['value'] as Map<String, dynamic>));
      case 'delete_meal':
        _removeMealFromIndex(m['id'] as String);
      case 'upsert_water':
        _indexWater(WaterEntry.fromJson(m['value'] as Map<String, dynamic>));
      case 'delete_water':
        _removeWaterFromIndex(m['id'] as String);
      case 'upsert_caffeine':
        _indexCaffeine(
          CaffeineEntry.fromJson(m['value'] as Map<String, dynamic>),
        );
      case 'delete_caffeine':
        _removeCaffeineFromIndex(m['id'] as String);
      case 'upsert_period':
        final rec = PeriodRecord.fromJson(m['value'] as Map<String, dynamic>);
        _periods[rec.id] = rec;
      case 'delete_period':
        _periods.remove(m['id'] as String);
      case 'upsert_period_day_log':
        final log = PeriodDayLog.fromJson(m['value'] as Map<String, dynamic>);
        if (log.isEmpty) {
          _periodDayLogs.remove(log.date);
        } else {
          _periodDayLogs[log.date] = log;
        }
      case 'delete_period_day_log':
        final d = LocalDate.parse(m['date'] as String);
        _periodDayLogs.remove(d);
      case 'upsert_weight':
        _indexWeight(WeightEntry.fromJson(m['value'] as Map<String, dynamic>));
      case 'delete_weight':
        _removeWeightFromIndex(m['id'] as String);
      case 'upsert_symptom':
        _indexSymptom(
          SymptomEntry.fromJson(m['value'] as Map<String, dynamic>),
        );
      case 'delete_symptom':
        _removeSymptomFromIndex(m['id'] as String);
    }
  }

  Future<void> _persistMutation(Map<String, dynamic> mutation) async {
    _applyMutationInMemory(mutation);
    await store.appendWalMutation(mutation);
    if (store.shouldCompact) {
      await compact();
    }
  }

  Future<void> compact() async {
    await store.writeSnapshot(exportDocument());
  }

  // --- Read Queries ---

  UserPreferences get preferences => _preferences;
  NutritionGoals get nutritionGoals => _nutritionGoals;

  List<FoodItem> get allFoods {
    final list = _foods.values.toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  List<FoodItem> get customFoods =>
      allFoods.where((f) => f.source == FoodSource.custom).toList();

  List<FoodItem> get favoriteFoods =>
      allFoods.where((f) => f.isFavorite).toList();

  FoodItem? getFoodById(String id) => _foods[id];

  FoodItem? findFoodByBarcode(String barcode) {
    final trimmed = barcode.trim();
    for (final f in _foods.values) {
      if (f.barcode == trimmed) return f;
    }
    return null;
  }

  List<MealEntry> mealsForDate(LocalDate date) {
    final list = List<MealEntry>.from(_mealsByDate[date] ?? const []);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  MealEntry? getMealById(String id) => _meals[id];

  List<MealEntry> get allMeals => _meals.values.toList();

  List<MealEntry> recentMeals({int limit = 30}) {
    final list = _meals.values.toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list.take(limit).toList();
  }

  List<WaterEntry> watersForDate(LocalDate date) {
    final list = List<WaterEntry>.from(_watersByDate[date] ?? const []);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  WaterEntry? getWaterById(String id) => _waters[id];

  List<WaterEntry> get allWaters => _waters.values.toList();

  List<CaffeineEntry> caffeinesForDate(LocalDate date) {
    final list = List<CaffeineEntry>.from(_caffeinesByDate[date] ?? const []);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  CaffeineEntry? getCaffeineById(String id) => _caffeines[id];

  List<CaffeineEntry> get allCaffeines => _caffeines.values.toList();

  List<PeriodRecord> get allPeriods {
    final list = _periods.values.toList();
    list.sort((a, b) => a.startDate.compareTo(b.startDate));
    return list;
  }

  PeriodRecord? getPeriodById(String id) => _periods[id];

  PeriodDayLog? periodDayLogForDate(LocalDate date) => _periodDayLogs[date];

  List<PeriodDayLog> get allPeriodDayLogs {
    final list = _periodDayLogs.values.toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  List<WeightEntry> weightsForDate(LocalDate date) {
    final list = List<WeightEntry>.from(_weightsByDate[date] ?? const []);
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  WeightEntry? getWeightById(String id) => _weights[id];

  List<WeightEntry> get allWeights {
    final list = _weights.values.toList();
    list.sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  WeightEntry? get latestWeight {
    if (_weights.isEmpty) return null;
    WeightEntry? best;
    for (final w in _weights.values) {
      if (best == null || w.date.isAfter(best.date)) {
        best = w;
      }
    }
    return best;
  }

  List<SymptomEntry> symptomsForDate(LocalDate date) {
    final list = List<SymptomEntry>.from(_symptomsByDate[date] ?? const []);
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  SymptomEntry? getSymptomById(String id) => _symptoms[id];

  List<SymptomEntry> get allSymptoms => _symptoms.values.toList();

  List<String> get distinctSymptomNames {
    final counts = <String, int>{};
    final canonical = <String, String>{};
    for (final s in _symptoms.values) {
      final lower = s.name.trim().toLowerCase();
      if (lower.isEmpty) continue;
      counts[lower] = (counts[lower] ?? 0) + 1;
      canonical.putIfAbsent(lower, () => s.name.trim());
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final cmp = counts[b]!.compareTo(counts[a]!);
        return cmp != 0 ? cmp : a.compareTo(b);
      });
    return keys.map((k) => canonical[k]!).toList();
  }

  List<SymptomEntry> symptomsByName(String name) {
    final target = name.trim().toLowerCase();
    final list = _symptoms.values
        .where((s) => s.name.trim().toLowerCase() == target)
        .toList();
    list.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return list;
  }

  int get totalDiaryEntryCount =>
      _meals.length +
      _waters.length +
      _caffeines.length +
      _periods.length +
      _periodDayLogs.length +
      _weights.length +
      _symptoms.length;

  // --- Mutations ---

  Future<void> setPreferences(UserPreferences prefs) => _persistMutation({
        'op': 'set_preferences',
        'value': prefs.toJson(),
      });

  Future<void> setNutritionGoals(NutritionGoals goals) => _persistMutation({
        'op': 'set_nutrition_goals',
        'value': goals.toJson(),
      });

  Future<void> upsertFood(FoodItem food) => _persistMutation({
        'op': 'upsert_food',
        'value': food.toJson(),
      });

  Future<void> deleteFood(String id) => _persistMutation({
        'op': 'delete_food',
        'id': id,
      });

  Future<void> upsertMeal(MealEntry entry) => _persistMutation({
        'op': 'upsert_meal',
        'value': entry.toJson(),
      });

  Future<void> deleteMeal(String id) => _persistMutation({
        'op': 'delete_meal',
        'id': id,
      });

  Future<void> upsertWater(WaterEntry entry) => _persistMutation({
        'op': 'upsert_water',
        'value': entry.toJson(),
      });

  Future<void> deleteWater(String id) => _persistMutation({
        'op': 'delete_water',
        'id': id,
      });

  Future<void> upsertCaffeine(CaffeineEntry entry) => _persistMutation({
        'op': 'upsert_caffeine',
        'value': entry.toJson(),
      });

  Future<void> deleteCaffeine(String id) => _persistMutation({
        'op': 'delete_caffeine',
        'id': id,
      });

  Future<void> upsertPeriod(PeriodRecord record) => _persistMutation({
        'op': 'upsert_period',
        'value': record.toJson(),
      });

  Future<void> deletePeriod(String id) => _persistMutation({
        'op': 'delete_period',
        'id': id,
      });

  Future<void> upsertPeriodDayLog(PeriodDayLog log) {
    if (log.isEmpty) {
      return _persistMutation({
        'op': 'delete_period_day_log',
        'date': log.date.toIsoString(),
      });
    }
    return _persistMutation({
      'op': 'upsert_period_day_log',
      'value': log.toJson(),
    });
  }

  Future<void> deletePeriodDayLog(LocalDate date) => _persistMutation({
        'op': 'delete_period_day_log',
        'date': date.toIsoString(),
      });

  Future<void> upsertWeight(WeightEntry entry) => _persistMutation({
        'op': 'upsert_weight',
        'value': entry.toJson(),
      });

  Future<void> deleteWeight(String id) => _persistMutation({
        'op': 'delete_weight',
        'id': id,
      });

  Future<void> upsertSymptom(SymptomEntry entry) => _persistMutation({
        'op': 'upsert_symptom',
        'value': entry.toJson(),
      });

  Future<void> deleteSymptom(String id) => _persistMutation({
        'op': 'delete_symptom',
        'id': id,
      });

  // --- Full Document Export / Atomic Replace / Secure Wipe ---

  HealthDocument exportDocument() {
    return HealthDocument(
      exportedAt: clock.nowIsoString(),
      preferences: _preferences,
      nutritionGoals: _nutritionGoals,
      foods: allFoods,
      mealEntries: allMeals..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
      waterEntries: allWaters
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
      caffeineEntries: allCaffeines
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
      periodRecords: allPeriods,
      periodDayLogs: allPeriodDayLogs,
      weightEntries: allWeights,
      symptomEntries: allSymptoms
        ..sort((a, b) => a.timestamp.compareTo(b.timestamp)),
    );
  }

  /// Atomically replaces the entire working dataset with [document] and writes
  /// a freshly encrypted compacted snapshot to disk.
  Future<void> replaceWithDocument(HealthDocument document) async {
    await store.writeSnapshot(document);
    _applyDocumentInMemory(document);
  }

  /// Securely wipes all local vault data and optionally rekeys with a fresh
  /// 32-byte key (used on Android after rotating the Keystore-wrapped key).
  Future<void> wipeAll({List<int>? newMasterKey}) async {
    await store.wipeFiles();
    if (newMasterKey != null) {
      await store.rekey(newMasterKey);
    }
    _clearInMemory();
  }
}
