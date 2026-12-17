/// Wasser- und Koffeinprotokoll im Ernährungstagebuch.
library;

import '../util/dates.dart';
import 'record.dart';

/// Ein protokolliertes Wasservolumen.
class WaterLog implements Record {
  const WaterLog({
    required this.id,
    required this.date,
    this.time,
    required this.amountMl,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WaterLog.fromJson(Map<String, Object?> json) {
    final amount = requireNonNegative(json, 'amount_ml');
    if (amount > 20000) {
      invalid('Feld "amount_ml" übersteigt den plausiblen Bereich (20 000 ml).');
    }
    return WaterLog(
      id: requireString(json, 'id', maxLength: 80),
      date: requireDate(json, 'date'),
      time: optionalTime(json, 'time'),
      amountMl: amount,
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  final LocalDate date;
  final String? time;

  /// Volumen in Millilitern.
  final double amountMl;

  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.water;

  WaterLog copyWith({
    String? id,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    double? amountMl,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WaterLog(
      id: id ?? this.id,
      date: date ?? this.date,
      time: clearTime ? null : (time ?? this.time),
      amountMl: amountMl ?? this.amountMl,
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
        'amount_ml': amountMl,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}

/// Zusätzlich aufgenommenes Koffein (nicht aus Lebensmitteln).
class CaffeineLog implements Record {
  const CaffeineLog({
    required this.id,
    required this.date,
    this.time,
    required this.amountMg,
    this.label,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CaffeineLog.fromJson(Map<String, Object?> json) {
    final amount = requireNonNegative(json, 'amount_mg');
    if (amount > 5000) {
      invalid('Feld "amount_mg" übersteigt den plausiblen Bereich (5 000 mg).');
    }
    return CaffeineLog(
      id: requireString(json, 'id', maxLength: 80),
      date: requireDate(json, 'date'),
      time: optionalTime(json, 'time'),
      amountMg: amount,
      label: optionalString(json, 'label', maxLength: 120),
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  final LocalDate date;
  final String? time;

  /// Koffeinmenge in Milligramm.
  final double amountMg;

  /// Freiwillige Bezeichnung, z. B. „Filterkaffee“.
  final String? label;

  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.caffeine;

  CaffeineLog copyWith({
    String? id,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    double? amountMg,
    String? label,
    bool clearLabel = false,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CaffeineLog(
      id: id ?? this.id,
      date: date ?? this.date,
      time: clearTime ? null : (time ?? this.time),
      amountMg: amountMg ?? this.amountMg,
      label: clearLabel ? null : (label ?? this.label),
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
        'amount_mg': amountMg,
        if (label != null) 'label': label,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}
