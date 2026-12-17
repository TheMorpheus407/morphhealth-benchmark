/// Gewichtseinträge.
library;

import '../util/dates.dart';
import '../util/json.dart';
import 'record.dart';

/// Einheit für Eingabe und Anzeige.
enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.key);

  final String key;
}

/// Umrechnungsfaktor Pfund → Kilogramm (internationales Avoirdupois-Pfund).
const double kPoundsPerKilogram = 2.2046226218487757;

double kilogramsToPounds(double kg) => kg * kPoundsPerKilogram;

double poundsToKilograms(double lb) => lb / kPoundsPerKilogram;

/// Ein Gewichtseintrag zu einem Kalendertag.
///
/// Gespeichert wird der kanonische Wert in Kilogramm sowie der Wert und die
/// Einheit, wie der Nutzer sie eingegeben hat. So bleibt die Anzeige in der
/// gewählten Einheit exakt, und Verläufe bleiben einheitenunabhängig.
class WeightEntry implements Record {
  const WeightEntry({
    required this.id,
    required this.date,
    this.time,
    required this.kg,
    required this.enteredValue,
    required this.enteredUnit,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Erzeugt einen Eintrag aus einem in [unit] eingegebenen Wert.
  factory WeightEntry.fromInput({
    required String id,
    required LocalDate date,
    String? time,
    required double value,
    required WeightUnit unit,
    String? note,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) {
    if (value <= 0 || !value.isFinite) {
      invalid('Das Gewicht muss größer als 0 sein.');
    }
    if (value > 1500) {
      invalid('Das Gewicht übersteigt den plausiblen Bereich.');
    }
    final kg = unit == WeightUnit.kg ? value : poundsToKilograms(value);
    return WeightEntry(
      id: id,
      date: date,
      time: time,
      kg: roundTo(kg, 6),
      enteredValue: value,
      enteredUnit: unit,
      note: note,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  factory WeightEntry.fromJson(Map<String, Object?> json) {
    final kg = requireNonNegative(json, 'kg');
    if (kg <= 0 || kg > 1500) {
      invalid('Feld "kg" liegt außerhalb des plausiblen Bereichs.');
    }
    final unit = requireEnum(json, 'entered_unit', WeightUnit.values, (e) => e.key);
    final entered = readDouble(json['entered_value']);
    return WeightEntry(
      id: requireString(json, 'id', maxLength: 80),
      date: requireDate(json, 'date'),
      time: optionalTime(json, 'time'),
      kg: kg,
      enteredValue: entered == null || entered <= 0
          ? (unit == WeightUnit.kg ? kg : kilogramsToPounds(kg))
          : entered,
      enteredUnit: unit,
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  final LocalDate date;
  final String? time;

  /// Kanonischer Wert in Kilogramm.
  final double kg;

  /// Wert in der Einheit, in der er eingegeben wurde.
  final double enteredValue;

  final WeightUnit enteredUnit;

  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.weight;

  /// Wert in [unit].
  double valueIn(WeightUnit unit) =>
      unit == WeightUnit.kg ? kg : kilogramsToPounds(kg);

  WeightEntry copyWith({
    String? id,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    double? kg,
    double? enteredValue,
    WeightUnit? enteredUnit,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WeightEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      time: clearTime ? null : (time ?? this.time),
      kg: kg ?? this.kg,
      enteredValue: enteredValue ?? this.enteredValue,
      enteredUnit: enteredUnit ?? this.enteredUnit,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'date': date.toIso(),
        if (time != null) 'time': time,
        'kg': kg,
        'entered_value': enteredValue,
        'entered_unit': enteredUnit.key,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}
