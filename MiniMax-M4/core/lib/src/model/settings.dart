/// Einstellungen und freiwillige Tagesziele.
library;

import '../util/json.dart';
import 'nutrients.dart';
import 'record.dart';
import 'weight.dart';

/// Die vier Bereiche der App.
enum Area {
  nutrition('nutrition'),
  cycle('cycle'),
  weight('weight'),
  symptoms('symptoms');

  const Area(this.key);

  final String key;

  static Area? fromKey(String key) {
    for (final area in Area.values) {
      if (area.key == key) return area;
    }
    return null;
  }
}

/// Darstellungsvorgabe für die Oberfläche.
enum ThemeSetting {
  system('system'),
  light('light'),
  dark('dark');

  const ThemeSetting(this.key);

  final String key;
}

/// Freiwillige Tagesziele. `null` bedeutet „kein Ziel gesetzt“.
class Goals {
  const Goals({
    this.waterMl,
    this.energyKcal,
    this.proteinG,
    this.carbohydratesG,
    this.fatG,
  });

  factory Goals.fromJson(Object? json) {
    final map = readMap(json);
    if (map == null) return const Goals();
    return Goals(
      waterMl: optionalNonNegative(map, 'water_ml'),
      energyKcal: optionalNonNegative(map, 'energy_kcal'),
      proteinG: optionalNonNegative(map, 'protein_g'),
      carbohydratesG: optionalNonNegative(map, 'carbohydrates_g'),
      fatG: optionalNonNegative(map, 'fat_g'),
    );
  }

  final double? waterMl;
  final double? energyKcal;
  final double? proteinG;
  final double? carbohydratesG;
  final double? fatG;

  /// Ziel für einen Nährstoff oder `null`.
  double? forNutrient(Nutrient nutrient) {
    switch (nutrient) {
      case Nutrient.energyKcal:
        return energyKcal;
      case Nutrient.protein:
        return proteinG;
      case Nutrient.carbohydrates:
        return carbohydratesG;
      case Nutrient.fat:
        return fatG;
      default:
        return null;
    }
  }

  bool get hasAny =>
      waterMl != null ||
      energyKcal != null ||
      proteinG != null ||
      carbohydratesG != null ||
      fatG != null;

  Goals copyWith({
    double? waterMl,
    bool clearWater = false,
    double? energyKcal,
    bool clearEnergy = false,
    double? proteinG,
    bool clearProtein = false,
    double? carbohydratesG,
    bool clearCarbohydrates = false,
    double? fatG,
    bool clearFat = false,
  }) {
    return Goals(
      waterMl: clearWater ? null : (waterMl ?? this.waterMl),
      energyKcal: clearEnergy ? null : (energyKcal ?? this.energyKcal),
      proteinG: clearProtein ? null : (proteinG ?? this.proteinG),
      carbohydratesG:
          clearCarbohydrates ? null : (carbohydratesG ?? this.carbohydratesG),
      fatG: clearFat ? null : (fatG ?? this.fatG),
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        if (waterMl != null) 'water_ml': waterMl,
        if (energyKcal != null) 'energy_kcal': energyKcal,
        if (proteinG != null) 'protein_g': proteinG,
        if (carbohydratesG != null) 'carbohydrates_g': carbohydratesG,
        if (fatG != null) 'fat_g': fatG,
      };
}

/// Einstellungen der Installation. Es gibt genau einen Datensatz mit fester
/// Kennung.
class AppSettings implements Record {
  const AppSettings({
    this.locale = 'de',
    this.weightUnit = WeightUnit.kg,
    this.areasVisible = const <Area, bool>{
      Area.nutrition: true,
      Area.cycle: true,
      Area.weight: true,
      Area.symptoms: true,
    },
    this.goals = const Goals(),
    this.onlineSearchEnabled = true,
    this.cycleForecastEnabled = true,
    this.theme = ThemeSetting.system,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final locale = optionalString(json, 'locale', maxLength: 8) ?? 'de';
    if (locale != 'de' && locale != 'en') {
      invalid('Feld "locale" muss "de" oder "en" sein.');
    }
    final areas = <Area, bool>{
      for (final area in Area.values) area: true,
    };
    final rawAreas = readMap(json['areas']);
    if (rawAreas != null) {
      for (final entry in rawAreas.entries) {
        final area = Area.fromKey(entry.key);
        if (area == null) continue;
        final value = readBool(entry.value);
        if (value != null) areas[area] = value;
      }
    }
    return AppSettings(
      locale: locale,
      weightUnit: requireEnum(json, 'weight_unit', WeightUnit.values, (e) => e.key),
      areasVisible: areas,
      goals: Goals.fromJson(json['goals']),
      onlineSearchEnabled: readBool(json['online_search_enabled']) ?? true,
      cycleForecastEnabled: readBool(json['cycle_forecast_enabled']) ?? true,
      theme: json['theme'] == null
          ? ThemeSetting.system
          : requireEnum(json, 'theme', ThemeSetting.values, (e) => e.key),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  /// Feste Kennung des einzigen Einstellungsdatensatzes.
  static const String fixedId = 'settings';

  /// Voreinstellungen einer frischen Installation.
  factory AppSettings.defaults({required DateTime now}) => AppSettings(
        createdAt: now,
        updatedAt: now,
      );

  /// Sprache der Oberfläche: `de` oder `en`. Voreinstellung ist Deutsch.
  final String locale;

  final WeightUnit weightUnit;

  /// Welche Bereiche in der Übersicht erscheinen.
  final Map<Area, bool> areasVisible;

  final Goals goals;

  /// Ob die Online-Lebensmittelsuche verwendet werden darf.
  final bool onlineSearchEnabled;

  /// Ob die persönliche Zykluseinschätzung angezeigt wird.
  final bool cycleForecastEnabled;

  final ThemeSetting theme;

  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  String get id => fixedId;

  @override
  RecordKind get kind => RecordKind.settings;

  bool isAreaVisible(Area area) => areasVisible[area] ?? true;

  bool get anyAreaVisible => Area.values.any(isAreaVisible);

  AppSettings copyWith({
    String? locale,
    WeightUnit? weightUnit,
    Map<Area, bool>? areasVisible,
    Goals? goals,
    bool? onlineSearchEnabled,
    bool? cycleForecastEnabled,
    ThemeSetting? theme,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      weightUnit: weightUnit ?? this.weightUnit,
      areasVisible: areasVisible ?? this.areasVisible,
      goals: goals ?? this.goals,
      onlineSearchEnabled: onlineSearchEnabled ?? this.onlineSearchEnabled,
      cycleForecastEnabled: cycleForecastEnabled ?? this.cycleForecastEnabled,
      theme: theme ?? this.theme,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': fixedId,
        'locale': locale,
        'weight_unit': weightUnit.key,
        'areas': <String, bool>{
          for (final area in Area.values) area.key: isAreaVisible(area),
        },
        'goals': goals.toJson(),
        'online_search_enabled': onlineSearchEnabled,
        'cycle_forecast_enabled': cycleForecastEnabled,
        'theme': theme.key,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}
