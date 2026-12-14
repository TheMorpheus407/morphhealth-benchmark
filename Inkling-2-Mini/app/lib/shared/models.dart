import 'nutrition.dart';

/// Lokale Uhrzeit "HH:mm" (optional) und Datum "YYYY-MM-DD".
class LocalDateTime {
  final String date; // YYYY-MM-DD
  final String? time; // HH:mm

  const LocalDateTime(this.date, [this.time]);

  Map<String, dynamic> toJson() => {'date': date, if (time != null) 'time': time};

  static LocalDateTime fromJson(Map<String, dynamic> json) =>
      LocalDateTime(json['date'] as String, json['time'] as String?);

  @override
  String toString() => time == null ? date : '$date $time';
}

/// Eingabe-/Anzeigeeinheiten für Lebensmittelmengen.
enum QuantityUnit { grams, milliliters, portions }

QuantityUnit quantityUnitFromName(String name) {
  switch (name) {
    case 'g':
    case 'grams':
      return QuantityUnit.grams;
    case 'ml':
    case 'milliliters':
      return QuantityUnit.milliliters;
    case 'portion':
    case 'portions':
      return QuantityUnit.portions;
    default:
      throw ArgumentError('Unbekannte Mengeneinheit: $name');
  }
}

String quantityUnitName(QuantityUnit unit) {
  switch (unit) {
    case QuantityUnit.grams:
      return 'g';
    case QuantityUnit.milliliters:
      return 'ml';
    case QuantityUnit.portions:
      return 'portion';
  }
}

/// Mahlzeitenenzuordnung.
enum Meal { breakfast, lunch, dinner, snack }

Meal mealFromName(String name) {
  switch (name) {
    case 'breakfast':
      return Meal.breakfast;
    case 'lunch':
      return Meal.lunch;
    case 'dinner':
      return Meal.dinner;
    case 'snack':
      return Meal.snack;
    default:
      throw ArgumentError('Unbekannte Mahlzeit: $name');
  }
}

String mealName(Meal meal) {
  switch (meal) {
    case Meal.breakfast:
      return 'breakfast';
    case Meal.lunch:
      return 'lunch';
    case Meal.dinner:
      return 'dinner';
    case Meal.snack:
      return 'snack';
  }
}

/// Ein Lebensmittel (eigener Datensatz). Serviergröße optional.
class CustomFood {
  String id;
  String name;
  String sourceKind; // 'custom' | 'off'
  String? brand;
  String? barcode;
  double? portionSize; // in g oder ml (portionsgröße)
  String? portionUnit; // 'g' | 'ml'
  NutrientValues per100g;
  bool favorite;
  String? createdAt; // YYYY-MM-DD (lokal)

  CustomFood({
    required this.id,
    required this.name,
    this.sourceKind = 'custom',
    this.brand,
    this.barcode,
    this.portionSize,
    this.portionUnit,
    required this.per100g,
    this.favorite = false,
    this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sourceKind': sourceKind,
        if (brand != null) 'brand': brand,
        if (barcode != null) 'barcode': barcode,
        if (portionSize != null) 'portionSize': portionSize,
        if (portionUnit != null) 'portionUnit': portionUnit,
        'per100g': per100g.toJson(),
        'favorite': favorite,
        if (createdAt != null) 'createdAt': createdAt,
      };

  static CustomFood fromJson(Map<String, dynamic> json) => CustomFood(
        id: json['id'] as String,
        name: json['name'] as String,
        sourceKind: (json['sourceKind'] as String?) ?? 'custom',
        brand: json['brand'] as String?,
        barcode: json['barcode'] as String?,
        portionSize: (json['portionSize'] as num?)?.toDouble(),
        portionUnit: json['portionUnit'] as String?,
        per100g: NutrientValues.fromJson((json['per100g'] as Map<String, dynamic>?) ?? {}),
        favorite: (json['favorite'] as bool?) ?? false,
        createdAt: json['createdAt'] as String?,
      );

  CustomFood copyWith({
    String? id,
    String? name,
    String? brand,
    String? barcode,
    double? portionSize,
    String? portionUnit,
    NutrientValues? per100g,
    bool? favorite,
    String? createdAt,
    bool clearBrand = false,
    bool clearBarcode = false,
  }) =>
      CustomFood(
        id: id ?? this.id,
        name: name ?? this.name,
        sourceKind: sourceKind,
        brand: clearBrand ? null : (brand ?? this.brand),
        barcode: clearBarcode ? null : (barcode ?? this.barcode),
        portionSize: portionSize ?? this.portionSize,
        portionUnit: portionUnit ?? this.portionUnit,
        per100g: per100g ?? this.per100g,
        favorite: favorite ?? this.favorite,
        createdAt: createdAt ?? this.createdAt,
      );
}

/// Verzehreintag. Speichert einen Snapshot des Lebensmittels.
class NutritionEntry {
  String id;
  String foodId; // Snapshot-Referenz (Custom: id, OFF: barcode) oder 'custom:<id>'
  String foodName;
  String? foodBrand;
  String? foodBarcode;
  QuantityUnit unit;
  double quantity;
  Meal meal;
  LocalDateTime when;
  // Snapshot der Werte pro 100 g.
  NutrientValues per100g;
  double? portionSize; // in g oder ml (für Portionseinheit)
  String? portionUnit; // 'g' | 'ml'
  String? createdAt;

  NutritionEntry({
    required this.id,
    required this.foodId,
    required this.foodName,
    this.foodBrand,
    this.foodBarcode,
    required this.unit,
    required this.quantity,
    required this.meal,
    required this.when,
    required this.per100g,
    this.portionSize,
    this.portionUnit,
    this.createdAt,
  });

  NutrientValues scaledValues() {
    switch (unit) {
      case QuantityUnit.grams:
        return per100g.scaled(quantity / 100.0);
      case QuantityUnit.milliliters:
        return per100g.scaled(quantity / 100.0);
      case QuantityUnit.portions:
        // Ohne bekannte Portionsgröße nichts rechnen; die UI zeigt die Warnung.
        if (portionSize == null || portionSize! <= 0) return NutrientValues.empty();
        return per100g.scaled(quantity * portionSize! / 100.0);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'foodId': foodId,
        'foodName': foodName,
        if (foodBrand != null) 'foodBrand': foodBrand,
        if (foodBarcode != null) 'foodBarcode': foodBarcode,
        'unit': quantityUnitName(unit),
        'quantity': quantity,
        'meal': mealName(meal),
        'when': when.toJson(),
        'per100g': per100g.toJson(),
        if (portionSize != null) 'portionSize': portionSize,
        if (portionUnit != null) 'portionUnit': portionUnit,
        if (createdAt != null) 'createdAt': createdAt,
      };

  static NutritionEntry fromJson(Map<String, dynamic> json) => NutritionEntry(
        id: json['id'] as String,
        foodId: json['foodId'] as String,
        foodName: json['foodName'] as String,
        foodBrand: json['foodBrand'] as String?,
        foodBarcode: json['foodBarcode'] as String?,
        unit: quantityUnitFromName(json['unit'] as String),
        quantity: (json['quantity'] as num).toDouble(),
        meal: mealFromName(json['meal'] as String),
        when: LocalDateTime.fromJson(json['when'] as Map<String, dynamic>),
        per100g: NutrientValues.fromJson((json['per100g'] as Map<String, dynamic>?) ?? {}),
        portionSize: (json['portionSize'] as num?)?.toDouble(),
        portionUnit: json['portionUnit'] as String?,
        createdAt: json['createdAt'] as String?,
      );
}

/// Wassereinnahme.
class WaterLog {
  String id;
  String date; // YYYY-MM-DD
  int ml;
  String? time;

  WaterLog({required this.id, required this.date, required this.ml, this.time});

  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'ml': ml, if (time != null) 'time': time};

  static WaterLog fromJson(Map<String, dynamic> json) => WaterLog(
        id: json['id'] as String,
        date: json['date'] as String,
        ml: (json['ml'] as num).toInt(),
        time: json['time'] as String?,
      );

  WaterLog copyWith({int? ml, String? time, String? date}) => WaterLog(
        id: id,
        date: date ?? this.date,
        ml: ml ?? this.ml,
        time: time ?? this.time,
      );
}

/// Koffein-Erfassung (zusätzlich zur Koffein-Angabe der Lebensmittel).
class CaffeineLog {
  String id;
  String date; // YYYY-MM-DD
  int mg;
  String? time;

  CaffeineLog({required this.id, required this.date, required this.mg, this.time});

  Map<String, dynamic> toJson() => {'id': id, 'date': date, 'mg': mg, if (time != null) 'time': time};

  static CaffeineLog fromJson(Map<String, dynamic> json) => CaffeineLog(
        id: json['id'] as String,
        date: json['date'] as String,
        mg: (json['mg'] as num).toInt(),
        time: json['time'] as String?,
      );
}

/// Gewichtseintrag. Wert in kg.
class WeightEntry {
  String id;
  String date; // YYYY-MM-DD
  double kg;
  String? time;

  WeightEntry({required this.id, required this.date, required this.kg, this.time});

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'kg': kg,
        if (time != null) 'time': time,
      };

  static WeightEntry fromJson(Map<String, dynamic> json) => WeightEntry(
        id: json['id'] as String,
        date: json['date'] as String,
        kg: (json['kg'] as num).toDouble(),
        time: json['time'] as String?,
      );

  WeightEntry copyWith({String? date, double? kg, String? time}) => WeightEntry(
        id: id,
        date: date ?? this.date,
        kg: kg ?? this.kg,
        time: time ?? this.time,
      );
}

/// Symptomeintrag (unabhängig von Zyklus).
class SymptomEntry {
  String id;
  String name;
  int intensity; // 0..10
  String date; // YYYY-MM-DD
  String? time; // HH:mm
  String? note;

  SymptomEntry({
    required this.id,
    required this.name,
    required this.intensity,
    required this.date,
    this.time,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'intensity': intensity,
        'date': date,
        if (time != null) 'time': time,
        if (note != null && note!.isNotEmpty) 'note': note,
      };

  static SymptomEntry fromJson(Map<String, dynamic> json) => SymptomEntry(
        id: json['id'] as String,
        name: json['name'] as String,
        intensity: (json['intensity'] as num).toInt(),
        date: json['date'] as String,
        time: json['time'] as String?,
        note: json['note'] as String?,
      );

  SymptomEntry copyWith({
    String? name,
    int? intensity,
    String? date,
    String? time,
    String? note,
    bool clearNote = false,
  }) =>
      SymptomEntry(
        id: id,
        name: name ?? this.name,
        intensity: intensity ?? this.intensity,
        date: date ?? this.date,
        time: time ?? this.time,
        note: clearNote ? null : (note ?? this.note),
      );
}

/// Blutungsstärke.
enum FlowIntensity { spotting, light, medium, heavy }

FlowIntensity flowIntensityFromName(String name) {
  switch (name) {
    case 'spotting':
      return FlowIntensity.spotting;
    case 'light':
      return FlowIntensity.light;
    case 'medium':
      return FlowIntensity.medium;
    case 'heavy':
      return FlowIntensity.heavy;
    default:
      throw ArgumentError('Unbekannte Blutungsstärke: $name');
  }
}

String flowIntensityName(FlowIntensity i) {
  switch (i) {
    case FlowIntensity.spotting:
      return 'spotting';
    case FlowIntensity.light:
      return 'light';
    case FlowIntensity.medium:
      return 'medium';
    case FlowIntensity.heavy:
      return 'heavy';
  }
}

/// Periode. Ende null = läuft noch (aktuell).
class PeriodRecord {
  String id;
  String start; // YYYY-MM-DD
  String? end; // YYYY-MM-DD
  FlowIntensity intensity;
  String? note;

  PeriodRecord({
    required this.id,
    required this.start,
    this.end,
    required this.intensity,
    this.note,
  });

  bool get isOngoing => end == null;
  bool isActiveOn(String date) =>
      !isBefore(date, start) && (end == null || !isAfter(end!, date));

  static bool isBefore(String date, String other) => date.compareTo(other) < 0;
  static bool isAfter(String date, String other) => date.compareTo(other) > 0;

  int lengthDays(String today) {
    if (end == null) {
      final startDate = DateTime.parse(start);
      final todayDate = DateTime.parse(today);
      return (todayDate.difference(startDate).inDays + 1).clamp(0, 999);
    }
    final startDate = DateTime.parse(start);
    final endDate = DateTime.parse(end!);
    return (endDate.difference(startDate).inDays + 1).clamp(0, 999);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'start': start,
        if (end != null) 'end': end,
        'intensity': flowIntensityName(intensity),
        if (note != null) 'note': note,
      };

  static PeriodRecord fromJson(Map<String, dynamic> json) => PeriodRecord(
        id: json['id'] as String,
        start: json['start'] as String,
        end: json['end'] as String?,
        intensity: flowIntensityFromName(json['intensity'] as String? ?? 'light'),
        note: json['note'] as String?,
      );

  PeriodRecord copyWith({
    String? start,
    String? end,
    FlowIntensity? intensity,
    String? note,
    bool clearEnd = false,
    bool clearNote = false,
  }) =>
      PeriodRecord(
        id: id,
        start: start ?? this.start,
        end: clearEnd ? null : (end ?? this.end),
        intensity: intensity ?? this.intensity,
        note: clearNote ? null : (note ?? this.note),
      );
}

/// Tages-Ziele.
class DailyTargets {
  int? waterMl;
  int? caloriesKcal;
  int? proteinG;
  int? carbsG;
  int? fatG;

  DailyTargets({this.waterMl, this.caloriesKcal, this.proteinG, this.carbsG, this.fatG});

  Map<String, dynamic> toJson() => {
        if (waterMl != null) 'waterMl': waterMl,
        if (caloriesKcal != null) 'caloriesKcal': caloriesKcal,
        if (proteinG != null) 'proteinG': proteinG,
        if (carbsG != null) 'carbsG': carbsG,
        if (fatG != null) 'fatG': fatG,
      };

  static DailyTargets fromJson(Map<String, dynamic> json) => DailyTargets(
        waterMl: (json['waterMl'] as num?)?.toInt(),
        caloriesKcal: (json['caloriesKcal'] as num?)?.toInt(),
        proteinG: (json['proteinG'] as num?)?.toInt(),
        carbsG: (json['carbsG'] as num?)?.toInt(),
        fatG: (json['fatG'] as num?)?.toInt(),
      );

  DailyTargets copyWith({int? waterMl, int? caloriesKcal, int? proteinG, int? carbsG, int? fatG, bool clearWaterMl = false, bool clearCalories = false, bool clearProtein = false, bool clearCarbs = false, bool clearFat = false}) =>
      DailyTargets(
        waterMl: clearWaterMl ? null : (waterMl ?? this.waterMl),
        caloriesKcal: clearCalories ? null : (caloriesKcal ?? this.caloriesKcal),
        proteinG: clearProtein ? null : (proteinG ?? this.proteinG),
        carbsG: clearCarbs ? null : (carbsG ?? this.carbsG),
        fatG: clearFat ? null : (fatG ?? this.fatG),
      );
}

/// Einstellungen der Anwendung.
class Settings {
  String weightUnit; // 'kg' | 'lb'
  String locale; // 'system' | 'de' | 'en'
  bool cycleForecastEnabled;
  Map<String, bool> overviewSections; // 'nutrition'|'cycle'|'weight'|'symptoms'
  DailyTargets targets;

  Settings({
    this.weightUnit = 'kg',
    this.locale = 'system',
    this.cycleForecastEnabled = true,
    Map<String, bool>? overviewSections,
    DailyTargets? targets,
  })  : overviewSections = overviewSections ??
          {'nutrition': true, 'cycle': true, 'weight': true, 'symptoms': true},
        targets = targets ?? DailyTargets();

  Map<String, dynamic> toJson() => {
        'weightUnit': weightUnit,
        'locale': locale,
        'cycleForecastEnabled': cycleForecastEnabled,
        'overviewSections': overviewSections,
        'targets': targets.toJson(),
      };

  Settings copyWith({
    String? weightUnit,
    String? locale,
    bool? cycleForecastEnabled,
    Map<String, bool>? overviewSections,
    DailyTargets? targets,
  }) =>
      Settings(
        weightUnit: weightUnit ?? this.weightUnit,
        locale: locale ?? this.locale,
        cycleForecastEnabled: cycleForecastEnabled ?? this.cycleForecastEnabled,
        overviewSections: overviewSections ?? this.overviewSections,
        targets: targets ?? this.targets,
      );

  static Settings fromJson(Map<String, dynamic> json) => Settings(
        weightUnit: (json['weightUnit'] as String?) ?? 'kg',
        locale: (json['locale'] as String?) ?? 'system',
        cycleForecastEnabled: (json['cycleForecastEnabled'] as bool?) ?? true,
        overviewSections: Map<String, bool>.from((json['overviewSections'] as Map?) ?? {}),
        targets: DailyTargets.fromJson((json['targets'] as Map<String, dynamic>?) ?? {}),
      );
}

/// Der vollständige lokale Datenbestand.
class HealthData {
  Settings settings;
  List<CustomFood> customFoods;
  List<NutritionEntry> nutritionEntries;
  List<WaterLog> waterLogs;
  List<CaffeineLog> caffeineLogs;
  List<WeightEntry> weightEntries;
  List<SymptomEntry> symptoms;
  List<PeriodRecord> periods;

  HealthData({
    Settings? settings,
    List<CustomFood>? customFoods,
    List<NutritionEntry>? nutritionEntries,
    List<WaterLog>? waterLogs,
    List<CaffeineLog>? caffeineLogs,
    List<WeightEntry>? weightEntries,
    List<SymptomEntry>? symptoms,
    List<PeriodRecord>? periods,
  })  : settings = settings ?? Settings(),
        customFoods = customFoods ?? [],
        nutritionEntries = nutritionEntries ?? [],
        waterLogs = waterLogs ?? [],
        caffeineLogs = caffeineLogs ?? [],
        weightEntries = weightEntries ?? [],
        symptoms = symptoms ?? [],
        periods = periods ?? [];

  Map<String, dynamic> toJson() => {
        'settings': settings.toJson(),
        'customFoods': customFoods.map((f) => f.toJson()).toList(),
        'nutritionEntries': nutritionEntries.map((e) => e.toJson()).toList(),
        'waterLogs': waterLogs.map((w) => w.toJson()).toList(),
        'caffeineLogs': caffeineLogs.map((c) => c.toJson()).toList(),
        'weightEntries': weightEntries.map((w) => w.toJson()).toList(),
        'symptoms': symptoms.map((s) => s.toJson()).toList(),
        'periods': periods.map((p) => p.toJson()).toList(),
      };

  static HealthData fromJson(Map<String, dynamic> json) {
    return HealthData(
      settings: Settings.fromJson((json['settings'] as Map<String, dynamic>?) ?? {}),
      customFoods: ((json['customFoods'] as List?) ?? [])
          .map((f) => CustomFood.fromJson(f as Map<String, dynamic>))
          .toList(),
      nutritionEntries: ((json['nutritionEntries'] as List?) ?? [])
          .map((e) => NutritionEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      waterLogs: ((json['waterLogs'] as List?) ?? [])
          .map((w) => WaterLog.fromJson(w as Map<String, dynamic>))
          .toList(),
      caffeineLogs: ((json['caffeineLogs'] as List?) ?? [])
          .map((c) => CaffeineLog.fromJson(c as Map<String, dynamic>))
          .toList(),
      weightEntries: ((json['weightEntries'] as List?) ?? [])
          .map((w) => WeightEntry.fromJson(w as Map<String, dynamic>))
          .toList(),
      symptoms: ((json['symptoms'] as List?) ?? [])
          .map((s) => SymptomEntry.fromJson(s as Map<String, dynamic>))
          .toList(),
      periods: ((json['periods'] as List?) ?? [])
          .map((p) => PeriodRecord.fromJson(p as Map<String, dynamic>))
          .toList(),
    );
  }

  bool get isEmpty =>
      customFoods.isEmpty &&
      nutritionEntries.isEmpty &&
      waterLogs.isEmpty &&
      caffeineLogs.isEmpty &&
      weightEntries.isEmpty &&
      symptoms.isEmpty &&
      periods.isEmpty;

  /// Validates internal consistency; throws FormatException.
  void validate() {
    final dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    for (final f in customFoods) {
      if (f.per100g.values.values.any((v) => v != null && (v.isNegative || v.isNaN || v.isInfinite))) {
        throw FormatException('Eigene Lebensmittel "${f.name}": ungültige Nährstoffwerte.');
      }
    }
    for (final e in nutritionEntries) {
      if (!dateRe.hasMatch(e.when.date)) throw FormatException('Verzehreintag "${e.foodName}": invalide Datum "${e.when.date}".');
      if (e.quantity < 0) throw FormatException('Verzehreintag "${e.foodName}": negative Menge.');
    }
    for (final w in waterLogs) {
      if (!dateRe.hasMatch(w.date)) throw FormatException('Wassereintrag: ungültiges Datum "${w.date}".');
      if (w.ml < 0) throw FormatException('Wassereintrag: negative Menge.');
    }
    for (final c in caffeineLogs) {
      if (!dateRe.hasMatch(c.date)) throw FormatException('Koffeineintrag: ungültiges Datum "${c.date}".');
      if (c.mg < 0) throw FormatException('Koffeineintrag: negative Menge.');
    }
    for (final w in weightEntries) {
      if (!dateRe.hasMatch(w.date)) throw FormatException('Gewichtseintrag: ungültiges Datum "${w.date}".');
      if (w.kg <= 0) throw FormatException('Gewichtseintrag: ungültige Gewichtsangabe.');
    }
    for (final s in symptoms) {
      if (!dateRe.hasMatch(s.date)) throw FormatException('Symptomeintrag: ungültiges Datum "${s.date}".');
      if (s.intensity < 0 || s.intensity > 10) throw FormatException('Symptomeintrag "${s.name}": Intensität außerhalb 0..10.');
    }
    for (final p in periods) {
      if (!dateRe.hasMatch(p.start)) throw FormatException('Periode: ungültiges Startdatum "${p.start}".');
      if (p.end != null && !dateRe.hasMatch(p.end!)) throw FormatException('Periode: ungültiges Enddatum "${p.end}".');
      if (p.end != null && p.end!.compareTo(p.start) < 0) throw FormatException('Periode: Ende vor Beginn.');
    }
  }

  Map<String, int> counts() => {
        'customFoods': customFoods.length,
        'nutritionEntries': nutritionEntries.length,
        'waterLogs': waterLogs.length,
        'caffeineLogs': caffeineLogs.length,
        'weightEntries': weightEntries.length,
        'symptoms': symptoms.length,
        'periods': periods.length,
      };
}

/// Wird von der App und dem mh-CLI beim Export erzeugt.
class DataDocument {
  static const format = 'morphhealth-data';
  static const version = 1;

  final String exportedAt; // RFC3339
  final HealthData data;

  DataDocument({required this.exportedAt, required this.data});

  Map<String, dynamic> toJson() => {
        'format': DataDocument.format,
        'version': DataDocument.version,
        'exportedAt': exportedAt,
        'data': data.toJson(),
      };

  /// Parst und prüft zugleich. Wirft FormatException bei falschem
  /// Format/in kompatibler Version, bevor etwas übernommen wird.
  static DataDocument fromJson(Map<String, dynamic> json) {
    final rawFormat = json['format'];
    final rawVersion = json['version'];
    final dataMap = (json['data'] as Map<String, dynamic>?);
    if (rawFormat != DataDocument.format) {
      throw FormatException('Falsches Format "$rawFormat", erwartet "${DataDocument.format}".');
    }
    if (rawVersion != DataDocument.version) {
      throw FormatException('Nicht unterstützte Version $rawVersion, erwartet ${DataDocument.version}.');
    }
    if (dataMap == null) {
      throw FormatException('Ungültiger Export: "data" fehlt.');
    }
    final healthData = HealthData.fromJson(dataMap);
    healthData.validate();
    return DataDocument(
      exportedAt: json['exportedAt'] as String? ?? '',
      data: healthData,
    );
  }
}
