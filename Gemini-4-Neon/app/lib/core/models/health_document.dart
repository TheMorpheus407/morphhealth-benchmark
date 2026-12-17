import 'food_item.dart';
import 'hydration_entry.dart';
import 'meal_entry.dart';
import 'nutrition_goals.dart';
import 'period_record.dart';
import 'symptom_entry.dart';
import 'user_preferences.dart';
import 'weight_entry.dart';

/// Complete, documented, machine-readable portable format (P07, P10).
///
/// Used identically for:
/// - Plaintext JSON export/import in the Android UI
/// - Payload inside passphrase-encrypted `.mhbackup` archives
/// - `./mh` `portable.export` and `portable.import`
/// - Encrypted local vault snapshots (`vault.enc`)
class HealthDocument {
  const HealthDocument({
    required this.exportedAt,
    required this.preferences,
    required this.nutritionGoals,
    required this.foods,
    required this.mealEntries,
    required this.waterEntries,
    required this.caffeineEntries,
    required this.periodRecords,
    required this.periodDayLogs,
    required this.weightEntries,
    required this.symptomEntries,
  });

  static const String formatId = 'morphhealth.portable';
  static const int currentSchemaVersion = 1;
  static const String appVersion = '1.0.0';

  factory HealthDocument.empty(String exportedAt) => HealthDocument(
        exportedAt: exportedAt,
        preferences: UserPreferences.defaults(),
        nutritionGoals: NutritionGoals.empty(),
        foods: const [],
        mealEntries: const [],
        waterEntries: const [],
        caffeineEntries: const [],
        periodRecords: const [],
        periodDayLogs: const [],
        weightEntries: const [],
        symptomEntries: const [],
      );

  factory HealthDocument.fromJson(Map<String, dynamic> json) {
    final format = json['format'];
    if (format != formatId) {
      throw FormatException(
        'Unsupported document format "$format" (expected "$formatId")',
      );
    }
    final version = json['schema_version'];
    if (version is! int || version != currentSchemaVersion) {
      throw FormatException(
        'Unsupported schema_version "$version" (expected $currentSchemaVersion)',
      );
    }

    final foods = _parseList(json['foods'], FoodItem.fromJson, 'foods');
    final meals =
        _parseList(json['meal_entries'], MealEntry.fromJson, 'meal_entries');
    final waters =
        _parseList(json['water_entries'], WaterEntry.fromJson, 'water_entries');
    final caffeines = _parseList(
      json['caffeine_entries'],
      CaffeineEntry.fromJson,
      'caffeine_entries',
    );
    final periods = _parseList(
      json['period_records'],
      PeriodRecord.fromJson,
      'period_records',
    );
    final periodLogs = _parseList(
      json['period_day_logs'],
      PeriodDayLog.fromJson,
      'period_day_logs',
    );
    final weights = _parseList(
      json['weight_entries'],
      WeightEntry.fromJson,
      'weight_entries',
    );
    final symptoms = _parseList(
      json['symptom_entries'],
      SymptomEntry.fromJson,
      'symptom_entries',
    );

    // Ensure ID uniqueness within collections where IDs are primary keys.
    _assertUniqueIds(foods.map((e) => e.id), 'foods');
    _assertUniqueIds(meals.map((e) => e.id), 'meal_entries');
    _assertUniqueIds(waters.map((e) => e.id), 'water_entries');
    _assertUniqueIds(caffeines.map((e) => e.id), 'caffeine_entries');
    _assertUniqueIds(periods.map((e) => e.id), 'period_records');
    _assertUniqueIds(
      periodLogs.map((e) => e.date.toIsoString()),
      'period_day_logs',
    );
    _assertUniqueIds(weights.map((e) => e.id), 'weight_entries');
    _assertUniqueIds(symptoms.map((e) => e.id), 'symptom_entries');

    return HealthDocument(
      exportedAt: (json['exported_at'] as String?) ?? '',
      preferences: UserPreferences.fromJson(
        json['preferences'] as Map<String, dynamic>?,
      ),
      nutritionGoals: NutritionGoals.fromJson(
        json['nutrition_goals'] as Map<String, dynamic>?,
      ),
      foods: foods,
      mealEntries: meals,
      waterEntries: waters,
      caffeineEntries: caffeines,
      periodRecords: periods,
      periodDayLogs: periodLogs,
      weightEntries: weights,
      symptomEntries: symptoms,
    );
  }

  static List<T> _parseList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) fromJson,
    String fieldName,
  ) {
    if (raw == null) return <T>[];
    if (raw is! List) {
      throw FormatException('Field "$fieldName" must be a JSON array');
    }
    final out = <T>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map<String, dynamic>) {
        throw FormatException(
          'Element $i of "$fieldName" must be a JSON object',
        );
      }
      try {
        out.add(fromJson(item));
      } catch (e) {
        throw FormatException('Invalid "$fieldName"[$i]: $e');
      }
    }
    return out;
  }

  static void _assertUniqueIds(Iterable<String> ids, String collection) {
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) {
        throw FormatException('Duplicate id "$id" in "$collection"');
      }
    }
  }

  final String exportedAt;
  final UserPreferences preferences;
  final NutritionGoals nutritionGoals;
  final List<FoodItem> foods;
  final List<MealEntry> mealEntries;
  final List<WaterEntry> waterEntries;
  final List<CaffeineEntry> caffeineEntries;
  final List<PeriodRecord> periodRecords;
  final List<PeriodDayLog> periodDayLogs;
  final List<WeightEntry> weightEntries;
  final List<SymptomEntry> symptomEntries;

  int get totalEntryCount =>
      mealEntries.length +
      waterEntries.length +
      caffeineEntries.length +
      periodRecords.length +
      periodDayLogs.length +
      weightEntries.length +
      symptomEntries.length;

  Map<String, int> get countsSummary => {
        'foods': foods.length,
        'meal_entries': mealEntries.length,
        'water_entries': waterEntries.length,
        'caffeine_entries': caffeineEntries.length,
        'period_records': periodRecords.length,
        'period_day_logs': periodDayLogs.length,
        'weight_entries': weightEntries.length,
        'symptom_entries': symptomEntries.length,
      };

  Map<String, dynamic> toJson() => {
        'format': formatId,
        'schema_version': currentSchemaVersion,
        'app_version': appVersion,
        'exported_at': exportedAt,
        'preferences': preferences.toJson(),
        'nutrition_goals': nutritionGoals.toJson(),
        'foods': foods.map((e) => e.toJson()).toList(),
        'meal_entries': mealEntries.map((e) => e.toJson()).toList(),
        'water_entries': waterEntries.map((e) => e.toJson()).toList(),
        'caffeine_entries': caffeineEntries.map((e) => e.toJson()).toList(),
        'period_records': periodRecords.map((e) => e.toJson()).toList(),
        'period_day_logs': periodDayLogs.map((e) => e.toJson()).toList(),
        'weight_entries': weightEntries.map((e) => e.toJson()).toList(),
        'symptom_entries': symptomEntries.map((e) => e.toJson()).toList(),
      };
}
