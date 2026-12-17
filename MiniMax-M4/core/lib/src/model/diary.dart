/// Verzehreinträge des Ernährungstagebuchs.
library;

import '../util/dates.dart';
import 'nutrients.dart';
import 'record.dart';

/// Einheit einer Mengenangabe.
enum QuantityUnit {
  g('g'),
  ml('ml'),
  portion('portion');

  const QuantityUnit(this.key);

  final String key;
}

/// Mahlzeitenzuordnung.
enum MealType {
  breakfast('breakfast'),
  lunch('lunch'),
  dinner('dinner'),
  snack('snack');

  const MealType(this.key);

  final String key;

  /// Reihenfolge der Anzeige.
  static const List<MealType> ordered = <MealType>[
    MealType.breakfast,
    MealType.lunch,
    MealType.dinner,
    MealType.snack,
  ];
}

/// Ein Verzehreintrag mit absolut berechneten Nährwerten.
///
/// Die Nährwerte werden beim Speichern aus dem Lebensmittel und der Menge
/// berechnet und als Momentaufnahme abgelegt. Spätere Änderungen am Lebensmittel
/// verändern bereits erfasste Einträge nicht mehr.
class DiaryEntry implements Record {
  const DiaryEntry({
    required this.id,
    required this.foodId,
    required this.foodName,
    this.brand,
    required this.quantity,
    required this.unit,
    required this.meal,
    required this.date,
    this.time,
    this.nutrients = const <Nutrient, double>{},
    this.approximate = false,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DiaryEntry.fromJson(Map<String, Object?> json) {
    return DiaryEntry(
      id: requireString(json, 'id', maxLength: 80),
      foodId: requireString(json, 'food_id', maxLength: 80),
      foodName: requireString(json, 'food_name', maxLength: 300),
      brand: optionalString(json, 'brand', maxLength: 300),
      quantity: requireNonNegative(json, 'quantity'),
      unit: requireEnum(json, 'unit', QuantityUnit.values, (e) => e.key),
      meal: requireEnum(json, 'meal', MealType.values, (e) => e.key),
      date: requireDate(json, 'date'),
      time: optionalTime(json, 'time'),
      nutrients: NutrientMapX.fromJson(json['nutrients']),
      approximate: readBoolApprox(json['approximate']),
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  /// Verweis auf das Lebensmittel; kann nach dessen Löschung verwaist sein.
  final String foodId;

  /// Name des Lebensmittels zum Zeitpunkt der Erfassung.
  final String foodName;

  final String? brand;

  final double quantity;

  final QuantityUnit unit;

  final MealType meal;

  final LocalDate date;

  /// Uhrzeit `HH:MM` in lokaler Wandzeit, optional.
  final String? time;

  /// Absolute Nährwerte dieses Eintrags.
  final NutrientMap nutrients;

  /// `true`, wenn eine Umrechnung über eine angenäherte Dichte erfolgte.
  final bool approximate;

  final String? note;

  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.diary;

  double get energyKcal => nutrients.valueOf(Nutrient.energyKcal);

  /// Kopie für ein anderes Datum – Grundlage für „erneut erfassen“.
  DiaryEntry copyFor({
    required String id,
    LocalDate? date,
    String? time,
    MealType? meal,
    double? quantity,
    QuantityUnit? unit,
    NutrientMap? nutrients,
    bool? approximate,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DiaryEntry(
      id: id,
      foodId: foodId,
      foodName: foodName,
      brand: brand,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      meal: meal ?? this.meal,
      date: date ?? this.date,
      time: time ?? this.time,
      nutrients: nutrients ?? this.nutrients,
      approximate: approximate ?? this.approximate,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'food_id': foodId,
        'food_name': foodName,
        if (brand != null) 'brand': brand,
        'quantity': quantity,
        'unit': unit.key,
        'meal': meal.key,
        'date': date.toIso(),
        if (time != null) 'time': time,
        'nutrients': nutrients.toJson(),
        if (approximate) 'approximate': true,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}

bool readBoolApprox(Object? value) => value == true || value == 'true' || value == 1;
