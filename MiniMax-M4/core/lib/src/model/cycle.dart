/// Periodenaufzeichnungen und Blutungsstärke.
library;

import '../util/dates.dart';
import 'record.dart';

/// Blutungsstärke eines Tages.
enum FlowIntensity {
  spotting('spotting'),
  light('light'),
  medium('medium'),
  heavy('heavy');

  const FlowIntensity(this.key);

  final String key;

  /// Sortierstufe für Vergleiche und Kalenderdarstellung.
  int get level => index;
}

/// Eine aufgezeichnete Periode mit Beginn und optionalem Ende.
///
/// Ein fehlendes Enddatum bedeutet „läuft noch“. Perioden dürfen sich nicht
/// überschneiden; das prüft der Zyklusdienst beim Speichern.
class Period implements Record {
  const Period({
    required this.id,
    required this.startDate,
    this.endDate,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Period.fromJson(Map<String, Object?> json) {
    final start = requireDate(json, 'start_date');
    final end = optionalDate(json, 'end_date');
    if (end != null && end.isBefore(start)) {
      invalid('Das Enddatum einer Periode darf nicht vor dem Beginn liegen.');
    }
    return Period(
      id: requireString(json, 'id', maxLength: 80),
      startDate: start,
      endDate: end,
      notes: optionalString(json, 'notes'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  final LocalDate startDate;

  /// Enddatum oder `null`, wenn die Periode noch andauert.
  final LocalDate? endDate;

  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.period;

  bool get isOpen => endDate == null;

  /// Länge in Tagen (einschließlich Beginn und Ende) oder `null`, wenn offen.
  int? get lengthInDays {
    final end = endDate;
    if (end == null) return null;
    return end.differenceInDays(startDate) + 1;
  }

  /// `true`, wenn [date] in dieser Periode liegt.
  bool covers(LocalDate date) {
    if (date.isBefore(startDate)) return false;
    final end = endDate;
    if (end == null) return true;
    return date.isOnOrBefore(end);
  }

  /// Alle Tage dieser Periode (bei offener Periode bis [until]).
  List<LocalDate> days({LocalDate? until}) {
    final end = endDate ?? until ?? startDate;
    final last = end.isBefore(startDate) ? startDate : end;
    final count = last.differenceInDays(startDate) + 1;
    return List<LocalDate>.generate(count, (i) => startDate.addDays(i), growable: false);
  }

  Period copyWith({
    String? id,
    LocalDate? startDate,
    LocalDate? endDate,
    bool clearEndDate = false,
    String? notes,
    bool clearNotes = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Period(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      notes: clearNotes ? null : (notes ?? this.notes),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'start_date': startDate.toIso(),
        if (endDate != null) 'end_date': endDate!.toIso(),
        if (notes != null) 'notes': notes,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}

/// Blutungsstärke und Notiz zu einem einzelnen Tag.
///
/// Blutunstage sind unabhängig von Perioden: so lässt sich auch Spotting
/// außerhalb einer Periode dokumentieren.
class BleedingDay implements Record {
  const BleedingDay({
    required this.id,
    required this.date,
    required this.intensity,
    this.notes,
    this.periodId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BleedingDay.fromJson(Map<String, Object?> json) {
    return BleedingDay(
      id: requireString(json, 'id', maxLength: 80),
      date: requireDate(json, 'date'),
      intensity: requireEnum(json, 'intensity', FlowIntensity.values, (e) => e.key),
      notes: optionalString(json, 'notes'),
      periodId: optionalString(json, 'period_id', maxLength: 80),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  final LocalDate date;
  final FlowIntensity intensity;
  final String? notes;

  /// Zugehörige Periode, falls der Tag innerhalb einer Periode liegt.
  final String? periodId;

  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.bleeding;

  BleedingDay copyWith({
    String? id,
    LocalDate? date,
    FlowIntensity? intensity,
    String? notes,
    bool clearNotes = false,
    String? periodId,
    bool clearPeriodId = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return BleedingDay(
      id: id ?? this.id,
      date: date ?? this.date,
      intensity: intensity ?? this.intensity,
      notes: clearNotes ? null : (notes ?? this.notes),
      periodId: clearPeriodId ? null : (periodId ?? this.periodId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'date': date.toIso(),
        'intensity': intensity.key,
        if (notes != null) 'notes': notes,
        if (periodId != null) 'period_id': periodId,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}
