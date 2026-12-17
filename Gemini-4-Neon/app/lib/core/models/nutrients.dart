/// Grouping of the 31 supported nutrients (P03).
enum NutrientGroup {
  energyAndMacros,
  extended,
  vitamins,
  minerals,
}

/// Canonical identifier for every nutrient required by P03:
/// - Energy (1) + Macronutrients (3)
/// - Extended (6): saturated fat, sugars, fiber, salt, sodium, caffeine
/// - Vitamins (13): A, C, D, E, K, B1, B2, B3, B5, B6, B7, B9, B12
/// - Minerals (8): calcium, iron, magnesium, potassium, zinc, selenium, iodine, phosphorus
enum NutrientKey {
  caloriesKcal('calories_kcal', 'kcal', NutrientGroup.energyAndMacros, 0),
  proteinG('protein_g', 'g', NutrientGroup.energyAndMacros, 1),
  carbsG('carbs_g', 'g', NutrientGroup.energyAndMacros, 1),
  fatG('fat_g', 'g', NutrientGroup.energyAndMacros, 1),
  saturatedFatG('saturated_fat_g', 'g', NutrientGroup.extended, 1),
  sugarsG('sugars_g', 'g', NutrientGroup.extended, 1),
  fiberG('fiber_g', 'g', NutrientGroup.extended, 1),
  saltG('salt_g', 'g', NutrientGroup.extended, 2),
  sodiumMg('sodium_mg', 'mg', NutrientGroup.extended, 1),
  caffeineMg('caffeine_mg', 'mg', NutrientGroup.extended, 1),
  vitaminAUg('vitamin_a_ug', 'µg', NutrientGroup.vitamins, 1),
  vitaminCMg('vitamin_c_mg', 'mg', NutrientGroup.vitamins, 1),
  vitaminDUg('vitamin_d_ug', 'µg', NutrientGroup.vitamins, 2),
  vitaminEMg('vitamin_e_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminKUg('vitamin_k_ug', 'µg', NutrientGroup.vitamins, 1),
  vitaminB1Mg('vitamin_b1_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminB2Mg('vitamin_b2_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminB3Mg('vitamin_b3_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminB5Mg('vitamin_b5_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminB6Mg('vitamin_b6_mg', 'mg', NutrientGroup.vitamins, 2),
  vitaminB7Ug('vitamin_b7_ug', 'µg', NutrientGroup.vitamins, 1),
  vitaminB9Ug('vitamin_b9_ug', 'µg', NutrientGroup.vitamins, 1),
  vitaminB12Ug('vitamin_b12_ug', 'µg', NutrientGroup.vitamins, 2),
  calciumMg('calcium_mg', 'mg', NutrientGroup.minerals, 1),
  ironMg('iron_mg', 'mg', NutrientGroup.minerals, 2),
  magnesiumMg('magnesium_mg', 'mg', NutrientGroup.minerals, 1),
  potassiumMg('potassium_mg', 'mg', NutrientGroup.minerals, 1),
  zincMg('zinc_mg', 'mg', NutrientGroup.minerals, 2),
  seleniumUg('selenium_ug', 'µg', NutrientGroup.minerals, 1),
  iodineUg('iodine_ug', 'µg', NutrientGroup.minerals, 1),
  phosphorusMg('phosphorus_mg', 'mg', NutrientGroup.minerals, 1);

  const NutrientKey(
    this.jsonKey,
    this.unit,
    this.group,
    this.displayDecimals,
  );

  final String jsonKey;
  final String unit;
  final NutrientGroup group;
  final int displayDecimals;

  static final Map<String, NutrientKey> _byJsonKey = {
    for (final k in values) k.jsonKey: k,
  };

  static NutrientKey? fromJsonKey(String key) => _byJsonKey[key];

  static List<NutrientKey> byGroup(NutrientGroup group) =>
      values.where((k) => k.group == group).toList(growable: false);
}

/// Immutable nutrient map supporting all 31 nutrients.
///
/// Missing entries represent "not specified / not declared" on a food item,
/// while `0.0` represents an explicitly known zero value. In day totals,
/// unspecified values contribute `0.0` while [recordedCount] tracks whether
/// any entry on that day carried data for a given nutrient.
class NutrientProfile {
  NutrientProfile([Map<NutrientKey, double>? values])
      : _values = values == null
            ? const {}
            : Map.unmodifiable({
                for (final e in values.entries)
                  if (e.value.isFinite && e.value >= 0) e.key: e.value,
              });

  factory NutrientProfile.empty() => NutrientProfile();

  factory NutrientProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) return NutrientProfile.empty();
    final map = <NutrientKey, double>{};
    for (final entry in json.entries) {
      final key = NutrientKey.fromJsonKey(entry.key);
      if (key == null) continue;
      final raw = entry.value;
      if (raw is num && raw.isFinite && raw >= 0) {
        map[key] = raw.toDouble();
      }
    }
    return NutrientProfile(map);
  }

  final Map<NutrientKey, double> _values;

  bool get isEmpty => _values.isEmpty;
  bool get isNotEmpty => _values.isNotEmpty;

  Map<NutrientKey, double> get values => _values;

  double? get(NutrientKey key) => _values[key];
  double getOrZero(NutrientKey key) => _values[key] ?? 0.0;
  bool contains(NutrientKey key) => _values.containsKey(key);

  double get caloriesKcal => getOrZero(NutrientKey.caloriesKcal);
  double get proteinG => getOrZero(NutrientKey.proteinG);
  double get carbsG => getOrZero(NutrientKey.carbsG);
  double get fatG => getOrZero(NutrientKey.fatG);
  double get saturatedFatG => getOrZero(NutrientKey.saturatedFatG);
  double get sugarsG => getOrZero(NutrientKey.sugarsG);
  double get fiberG => getOrZero(NutrientKey.fiberG);
  double get saltG => getOrZero(NutrientKey.saltG);
  double get sodiumMg => getOrZero(NutrientKey.sodiumMg);
  double get caffeineMg => getOrZero(NutrientKey.caffeineMg);

  NutrientProfile scale(double factor) {
    if (factor <= 0 || !factor.isFinite) return NutrientProfile.empty();
    final scaled = <NutrientKey, double>{};
    for (final entry in _values.entries) {
      scaled[entry.key] = _roundPrecision(entry.value * factor);
    }
    return NutrientProfile(scaled);
  }

  NutrientProfile withValue(NutrientKey key, double? value) {
    final copy = Map<NutrientKey, double>.from(_values);
    if (value == null || !value.isFinite || value < 0) {
      copy.remove(key);
    } else {
      copy[key] = value;
    }
    return NutrientProfile(copy);
  }

  /// Sums multiple nutrient profiles. For day summaries, all 31 keys are
  /// emitted in [toFullJson] with `0.0` when absent.
  static NutrientProfile sum(Iterable<NutrientProfile> profiles) {
    final totals = <NutrientKey, double>{};
    for (final profile in profiles) {
      for (final entry in profile._values.entries) {
        totals[entry.key] = (totals[entry.key] ?? 0.0) + entry.value;
      }
    }
    for (final key in totals.keys.toList()) {
      totals[key] = _roundPrecision(totals[key]!);
    }
    return NutrientProfile(totals);
  }

  /// Compact JSON serialization containing only populated nutrient keys.
  Map<String, double> toJson() {
    final out = <String, double>{};
    for (final key in NutrientKey.values) {
      final v = _values[key];
      if (v != null) {
        out[key.jsonKey] = _roundPrecision(v);
      }
    }
    return out;
  }

  /// Full JSON serialization emitting all 31 nutrient keys (0.0 if absent),
  /// useful for day totals and machine-readable API outputs.
  Map<String, double> toFullJson() {
    final out = <String, double>{};
    for (final key in NutrientKey.values) {
      out[key.jsonKey] = _roundPrecision(_values[key] ?? 0.0);
    }
    return out;
  }

  static double _roundPrecision(double value) {
    // Avoid IEEE-754 noise like 0.30000000000000004 while preserving µg precision.
    return (value * 10000).roundToDouble() / 10000;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! NutrientProfile) return false;
    if (_values.length != other._values.length) return false;
    for (final e in _values.entries) {
      if (other._values[e.key] != e.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered(
        _values.entries.map((e) => Object.hash(e.key, e.value)),
      );
}
