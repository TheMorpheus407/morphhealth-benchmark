import 'weight_entry.dart';

/// The four independent user-configurable health areas (P02, P06).
enum HealthModule {
  nutrition('nutrition'),
  cycle('cycle'),
  weight('weight'),
  symptoms('symptoms');

  const HealthModule(this.jsonValue);
  final String jsonValue;

  static HealthModule? fromJson(String? value) {
    for (final m in values) {
      if (m.jsonValue == value?.toLowerCase()) return m;
    }
    return null;
  }
}

/// Persistent local user preferences (P02, P04, P05, P07).
/// German (`de`) is the default language.
class UserPreferences {
  const UserPreferences({
    this.languageCode = 'de',
    this.visibleModules = const {
      HealthModule.nutrition,
      HealthModule.cycle,
      HealthModule.weight,
      HealthModule.symptoms,
    },
    this.weightUnit = WeightUnit.kg,
    this.cycleJournalOnly = false,
    this.onlineFoodSearchEnabled = true,
    this.foodApiBaseUrlOverride,
    this.waterQuickAmountsMl = const [150, 250, 330, 500],
    this.themeMode = 'system',
  });

  factory UserPreferences.defaults() => const UserPreferences();

  factory UserPreferences.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const UserPreferences();
    final lang = (json['language_code'] as String?)?.toLowerCase() == 'en'
        ? 'en'
        : 'de';
    Set<HealthModule> modules;
    final rawModules = json['visible_modules'];
    if (rawModules is List) {
      modules = rawModules
          .map((e) => HealthModule.fromJson(e?.toString()))
          .whereType<HealthModule>()
          .toSet();
    } else {
      modules = {
        HealthModule.nutrition,
        HealthModule.cycle,
        HealthModule.weight,
        HealthModule.symptoms,
      };
    }
    List<int> quickWater = const [150, 250, 330, 500];
    final rawWater = json['water_quick_amounts_ml'];
    if (rawWater is List) {
      final parsed = rawWater
          .whereType<num>()
          .map((e) => e.round())
          .where((e) => e > 0 && e <= 5000)
          .toList();
      if (parsed.isNotEmpty) quickWater = parsed;
    }
    final rawTheme = (json['theme_mode'] as String?)?.toLowerCase();
    final themeMode = (rawTheme == 'light' || rawTheme == 'dark')
        ? rawTheme!
        : 'system';

    final rawOverride = (json['food_api_base_url_override'] as String?)?.trim();
    return UserPreferences(
      languageCode: lang,
      visibleModules: modules,
      weightUnit: WeightUnit.fromJson(json['weight_unit'] as String?),
      cycleJournalOnly: json['cycle_journal_only'] == true,
      onlineFoodSearchEnabled: json['online_food_search_enabled'] != false,
      foodApiBaseUrlOverride:
          rawOverride != null && rawOverride.isNotEmpty ? rawOverride : null,
      waterQuickAmountsMl: quickWater,
      themeMode: themeMode,
    );
  }

  final String languageCode;
  final Set<HealthModule> visibleModules;
  final WeightUnit weightUnit;
  final bool cycleJournalOnly;
  final bool onlineFoodSearchEnabled;
  final String? foodApiBaseUrlOverride;
  final List<int> waterQuickAmountsMl;
  final String themeMode;

  bool isModuleVisible(HealthModule module) => visibleModules.contains(module);

  UserPreferences copyWith({
    String? languageCode,
    Set<HealthModule>? visibleModules,
    WeightUnit? weightUnit,
    bool? cycleJournalOnly,
    bool? onlineFoodSearchEnabled,
    String? foodApiBaseUrlOverride,
    bool clearFoodApiBaseUrlOverride = false,
    List<int>? waterQuickAmountsMl,
    String? themeMode,
  }) {
    return UserPreferences(
      languageCode: languageCode ?? this.languageCode,
      visibleModules: visibleModules ?? this.visibleModules,
      weightUnit: weightUnit ?? this.weightUnit,
      cycleJournalOnly: cycleJournalOnly ?? this.cycleJournalOnly,
      onlineFoodSearchEnabled:
          onlineFoodSearchEnabled ?? this.onlineFoodSearchEnabled,
      foodApiBaseUrlOverride: clearFoodApiBaseUrlOverride
          ? null
          : (foodApiBaseUrlOverride ?? this.foodApiBaseUrlOverride),
      waterQuickAmountsMl: waterQuickAmountsMl ?? this.waterQuickAmountsMl,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  Map<String, dynamic> toJson() => {
        'language_code': languageCode,
        'visible_modules': HealthModule.values
            .where(visibleModules.contains)
            .map((m) => m.jsonValue)
            .toList(),
        'weight_unit': weightUnit.jsonValue,
        'cycle_journal_only': cycleJournalOnly,
        'online_food_search_enabled': onlineFoodSearchEnabled,
        if (foodApiBaseUrlOverride != null &&
            foodApiBaseUrlOverride!.isNotEmpty)
          'food_api_base_url_override': foodApiBaseUrlOverride,
        'water_quick_amounts_ml': waterQuickAmountsMl,
        'theme_mode': themeMode,
      };
}
