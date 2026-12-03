import 'clock.dart';
import 'nutrients.dart';

String newId(String prefix) {
  final now = businessNow();
  final ms = now.microsecondsSinceEpoch.toRadixString(36);
  final r = now.microsecond.toRadixString(36);
  return '${prefix}_${ms}_$r';
}

String iso(DateTime value) => value.toIso8601String();

String dateKey(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

DateTime? parseDate(String? value) {
  if (value == null || value.isEmpty) return null;
  return DateTime.tryParse(value.length == 10 ? '${value}T00:00:00' : value);
}

/// The calendar day of a timestamp. We deliberately use the date part of the
/// stored ISO string so that an imported entry stays on the day its author
/// wrote down, independent of the device time zone.
String dayOf(String at) => at.length >= 10 ? at.substring(0, 10) : at;

double asDouble(Object? value, [double fallback = 0]) => switch (value) {
      num v => v.toDouble(),
      String v => double.tryParse(v) ?? fallback,
      _ => fallback,
    };

int asInt(Object? value, [int fallback = 0]) => switch (value) {
      num v => v.round(),
      String v => int.tryParse(v) ?? fallback,
      _ => fallback,
    };

String asString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

List<String> asStringList(Object? value) => value is List
    ? value.whereType<String>().toList()
    : <String>[];

class FoodItem {
  final String id;
  final String name;
  final String brand;
  final String barcode;
  final String source;
  final String servingLabel;
  final double servingGrams;
  final Map<String, double> per100g;
  final bool favorite;
  final String createdAt;

  const FoodItem({
    required this.id,
    required this.name,
    this.brand = '',
    this.barcode = '',
    this.source = 'custom',
    this.servingLabel = '1 Portion',
    this.servingGrams = 100,
    required this.per100g,
    this.favorite = false,
    this.createdAt = '',
  });

  FoodItem copyWith({
    String? name,
    String? brand,
    String? barcode,
    String? source,
    String? servingLabel,
    double? servingGrams,
    Map<String, double>? per100g,
    bool? favorite,
  }) =>
      FoodItem(
        id: id,
        name: name ?? this.name,
        brand: brand ?? this.brand,
        barcode: barcode ?? this.barcode,
        source: source ?? this.source,
        servingLabel: servingLabel ?? this.servingLabel,
        servingGrams: servingGrams ?? this.servingGrams,
        per100g: per100g ?? this.per100g,
        favorite: favorite ?? this.favorite,
        createdAt: createdAt,
      );

  factory FoodItem.fromJson(Map<String, Object?> json) => FoodItem(
        id: asString(json['id'], newId('food')),
        name: asString(json['name'], 'Lebensmittel'),
        brand: asString(json['brand']),
        barcode: asString(json['barcode']),
        source: asString(json['source'], 'custom'),
        servingLabel: asString(json['serving_label'], '1 Portion'),
        servingGrams: asDouble(json['serving_grams'], 100),
        per100g: nutrientsFromJson(
            json['per_100g'] is Map ? json['per_100g']! as Map<String, Object?> : {}),
        favorite: json['favorite'] == true,
        createdAt: asString(json['created_at']),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'brand': brand,
        'barcode': barcode,
        'source': source,
        'serving_label': servingLabel,
        'serving_grams': servingGrams,
        'per_100g': nutrientsToJson(per100g),
        'favorite': favorite,
        'created_at': createdAt,
      };
}

class ConsumptionEntry {
  final String id;
  final String foodId;
  final double amount;
  final String unit;
  final String meal;
  final String at;

  const ConsumptionEntry({
    required this.id,
    required this.foodId,
    required this.amount,
    this.unit = 'g',
    this.meal = 'snack',
    required this.at,
  });

  ConsumptionEntry copyWith({
    String? foodId,
    double? amount,
    String? unit,
    String? meal,
    String? at,
  }) =>
      ConsumptionEntry(
        id: id,
        foodId: foodId ?? this.foodId,
        amount: amount ?? this.amount,
        unit: unit ?? this.unit,
        meal: meal ?? this.meal,
        at: at ?? this.at,
      );

  factory ConsumptionEntry.fromJson(Map<String, Object?> json) =>
      ConsumptionEntry(
        id: asString(json['id'], newId('con')),
        foodId: asString(json['food_id']),
        amount: asDouble(json['amount'], 100),
        unit: asString(json['unit'], 'g'),
        meal: asString(json['meal'], 'snack'),
        at: asString(json['at'], json['date'] as String? ?? ''),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'food_id': foodId,
        'amount': amount,
        'unit': unit,
        'meal': meal,
        'at': at,
      };
}

class WaterEntry {
  final String id;
  final double amountMl;
  final String at;

  const WaterEntry({
    required this.id,
    required this.amountMl,
    required this.at,
  });

  factory WaterEntry.fromJson(Map<String, Object?> json) => WaterEntry(
        id: asString(json['id'], newId('water')),
        amountMl: asDouble(json['amount_ml'], 0),
        at: asString(json['at'], json['date'] as String? ?? ''),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'amount_ml': amountMl,
        'at': at,
      };
}

class CaffeineEntry {
  final String id;
  final double amountMg;
  final String at;
  final String note;

  const CaffeineEntry({
    required this.id,
    required this.amountMg,
    required this.at,
    this.note = '',
  });

  factory CaffeineEntry.fromJson(Map<String, Object?> json) => CaffeineEntry(
        id: asString(json['id'], newId('caf')),
        amountMg: asDouble(json['amount_mg'], 0),
        at: asString(json['at'], json['date'] as String? ?? ''),
        note: asString(json['note']),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'amount_mg': amountMg,
        'at': at,
        'note': note,
      };
}

class PeriodEntry {
  final String id;
  final String start;
  final String? end;
  final String flow;
  final String note;

  const PeriodEntry({
    required this.id,
    required this.start,
    this.end,
    this.flow = 'medium',
    this.note = '',
  });

  PeriodEntry copyWith({
    String? start,
    String? end,
    bool clearEnd = false,
    String? flow,
    String? note,
  }) =>
      PeriodEntry(
        id: id,
        start: start ?? this.start,
        end: clearEnd ? null : (end ?? this.end),
        flow: flow ?? this.flow,
        note: note ?? this.note,
      );

  factory PeriodEntry.fromJson(Map<String, Object?> json) => PeriodEntry(
        id: asString(json['id'], newId('per')),
        start: asString(json['start'], ''),
        end: json['end'] is String ? json['end'] as String : null,
        flow: asString(json['flow'], 'medium'),
        note: asString(json['note']),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'start': start,
        'end': end,
        'flow': flow,
        'note': note,
      };
}

class WeightEntry {
  final String id;
  final String date;
  final double kg;
  final String note;

  const WeightEntry({
    required this.id,
    required this.date,
    required this.kg,
    this.note = '',
  });

  WeightEntry copyWith({String? date, double? kg, String? note}) => WeightEntry(
        id: id,
        date: date ?? this.date,
        kg: kg ?? this.kg,
        note: note ?? this.note,
      );

  factory WeightEntry.fromJson(Map<String, Object?> json) => WeightEntry(
        id: asString(json['id'], newId('wt')),
        date: asString(json['date'], json['at'] as String? ?? ''),
        kg: asDouble(json['kg'], 0),
        note: asString(json['note']),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'date': date,
        'kg': kg,
        'note': note,
      };
}

class SymptomEntry {
  final String id;
  final String name;
  final int intensity;
  final String at;
  final String note;

  const SymptomEntry({
    required this.id,
    required this.name,
    required this.intensity,
    required this.at,
    this.note = '',
  });

  SymptomEntry copyWith({
    String? name,
    int? intensity,
    String? at,
    String? note,
  }) =>
      SymptomEntry(
        id: id,
        name: name ?? this.name,
        intensity: intensity ?? this.intensity,
        at: at ?? this.at,
        note: note ?? this.note,
      );

  factory SymptomEntry.fromJson(Map<String, Object?> json) => SymptomEntry(
        id: asString(json['id'], newId('sym')),
        name: asString(json['name'], 'Symptom'),
        intensity: asInt(json['intensity'], 0).clamp(0, 10),
        at: asString(json['at'], json['date'] as String? ?? ''),
        note: asString(json['note']),
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'intensity': intensity,
        'at': at,
        'note': note,
      };
}

const List<String> sectionKeys = ['nutrition', 'cycle', 'weight', 'symptoms'];

class AppSettings {
  final String locale;
  final String weightUnit;
  final List<String> visibleSections;
  final double goalWaterMl;
  final double goalKcal;
  final double goalProteinG;
  final double goalCarbsG;
  final double goalFatG;
  final String foodBaseUrl;
  final String foodUserAgent;

  const AppSettings({
    this.locale = 'de',
    this.weightUnit = 'kg',
    this.visibleSections = sectionKeys,
    this.goalWaterMl = 2000,
    this.goalKcal = 2000,
    this.goalProteinG = 50,
    this.goalCarbsG = 250,
    this.goalFatG = 70,
    this.foodBaseUrl = 'https://world.openfoodfacts.org',
    this.foodUserAgent = 'MorphHealth/1.0-rc3',
  });

  AppSettings copyWith({
    String? locale,
    String? weightUnit,
    List<String>? visibleSections,
    double? goalWaterMl,
    double? goalKcal,
    double? goalProteinG,
    double? goalCarbsG,
    double? goalFatG,
    String? foodBaseUrl,
    String? foodUserAgent,
  }) =>
      AppSettings(
        locale: locale ?? this.locale,
        weightUnit: weightUnit ?? this.weightUnit,
        visibleSections: visibleSections ?? this.visibleSections,
        goalWaterMl: goalWaterMl ?? this.goalWaterMl,
        goalKcal: goalKcal ?? this.goalKcal,
        goalProteinG: goalProteinG ?? this.goalProteinG,
        goalCarbsG: goalCarbsG ?? this.goalCarbsG,
        goalFatG: goalFatG ?? this.goalFatG,
        foodBaseUrl: foodBaseUrl ?? this.foodBaseUrl,
        foodUserAgent: foodUserAgent ?? this.foodUserAgent,
      );

  factory AppSettings.fromJson(Map<String, Object?> json) {
    final goals = json['goals'] is Map
        ? json['goals']! as Map<String, Object?>
        : <String, Object?>{};
    final visible = asStringList(json['visible_sections']);
    return AppSettings(
      locale: asString(json['locale'], 'de') == 'en' ? 'en' : 'de',
      weightUnit: asString(json['weight_unit'], 'kg') == 'lb' ? 'lb' : 'kg',
      visibleSections:
          visible.isEmpty ? sectionKeys : visible.where(sectionKeys.contains).toList(),
      goalWaterMl: asDouble(goals['water_ml'], 2000),
      goalKcal: asDouble(goals['kcal'], 2000),
      goalProteinG: asDouble(goals['protein_g'], 50),
      goalCarbsG: asDouble(goals['carbs_g'], 250),
      goalFatG: asDouble(goals['fat_g'], 70),
      foodBaseUrl: asString(goals['food_base_url'],
          asString(json['food_base_url'], 'https://world.openfoodfacts.org')),
      foodUserAgent: asString(goals['food_user_agent'],
          asString(json['food_user_agent'], 'MorphHealth/1.0-rc3')),
    );
  }

  Map<String, Object?> toJson() => {
        'locale': locale,
        'weight_unit': weightUnit,
        'visible_sections': visibleSections,
        'goals': {
          'water_ml': goalWaterMl,
          'kcal': goalKcal,
          'protein_g': goalProteinG,
          'carbs_g': goalCarbsG,
          'fat_g': goalFatG,
          'food_base_url': foodBaseUrl,
          'food_user_agent': foodUserAgent,
        },
      };
}

class HealthData {
  final int version;
  AppSettings settings;
  final List<FoodItem> foods;
  final List<ConsumptionEntry> consumptions;
  final List<WaterEntry> water;
  final List<CaffeineEntry> caffeine;
  final List<PeriodEntry> periods;
  final List<WeightEntry> weights;
  final List<SymptomEntry> symptoms;
  String updatedAt;

  HealthData({
    this.version = 1,
    required this.settings,
    List<FoodItem>? foods,
    List<ConsumptionEntry>? consumptions,
    List<WaterEntry>? water,
    List<CaffeineEntry>? caffeine,
    List<PeriodEntry>? periods,
    List<WeightEntry>? weights,
    List<SymptomEntry>? symptoms,
    this.updatedAt = '',
  })  : foods = foods ?? <FoodItem>[],
        consumptions = consumptions ?? <ConsumptionEntry>[],
        water = water ?? <WaterEntry>[],
        caffeine = caffeine ?? <CaffeineEntry>[],
        periods = periods ?? <PeriodEntry>[],
        weights = weights ?? <WeightEntry>[],
        symptoms = symptoms ?? <SymptomEntry>[];

  factory HealthData.empty({AppSettings? settings}) => HealthData(
        settings: settings ??
            AppSettings(
              foodBaseUrl: defaultFoodBaseUrl,
              foodUserAgent: defaultFoodUserAgent,
            ),
      );

  factory HealthData.fromJson(Map<String, Object?> json) => HealthData(
        version: asInt(json['version'], 1),
        settings: AppSettings.fromJson(json['settings'] is Map
            ? json['settings']! as Map<String, Object?>
            : <String, Object?>{}),
        foods: (json['foods'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(FoodItem.fromJson)
                .toList() ??
            <FoodItem>[],
        consumptions: (json['consumptions'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(ConsumptionEntry.fromJson)
                .toList() ??
            <ConsumptionEntry>[],
        water: (json['water'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(WaterEntry.fromJson)
                .toList() ??
            <WaterEntry>[],
        caffeine: (json['caffeine'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(CaffeineEntry.fromJson)
                .toList() ??
            <CaffeineEntry>[],
        periods: (json['periods'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(PeriodEntry.fromJson)
                .toList() ??
            <PeriodEntry>[],
        weights: (json['weights'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(WeightEntry.fromJson)
                .toList() ??
            <WeightEntry>[],
        symptoms: (json['symptoms'] as List?)
                ?.whereType<Map<String, Object?>>()
                .map(SymptomEntry.fromJson)
                .toList() ??
            <SymptomEntry>[],
        updatedAt: asString(json['updated_at']),
      );

  Map<String, Object?> toJson() => {
        'format': 'morphhealth.portable',
        'version': 1,
        'updated_at': updatedAt,
        'settings': settings.toJson(),
        'foods': foods.map((e) => e.toJson()).toList(),
        'consumptions': consumptions.map((e) => e.toJson()).toList(),
        'water': water.map((e) => e.toJson()).toList(),
        'caffeine': caffeine.map((e) => e.toJson()).toList(),
        'periods': periods.map((e) => e.toJson()).toList(),
        'weights': weights.map((e) => e.toJson()).toList(),
        'symptoms': symptoms.map((e) => e.toJson()).toList(),
      };

  int get entryCount =>
      consumptions.length +
      water.length +
      caffeine.length +
      periods.length +
      weights.length +
      symptoms.length;
}

const String defaultFoodBaseUrl = String.fromEnvironment(
  'MH_FOOD_BASE_URL',
  defaultValue: 'https://world.openfoodfacts.org',
);

const String defaultFoodUserAgent = String.fromEnvironment(
  'MH_FOOD_USER_AGENT',
  defaultValue: 'MorphHealth/1.0-rc3',
);
