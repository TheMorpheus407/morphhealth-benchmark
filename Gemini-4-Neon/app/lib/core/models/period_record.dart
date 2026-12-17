import 'local_date.dart';

/// Bleeding intensity including spotting (P04).
enum FlowIntensity {
  none('none'),
  spotting('spotting'),
  light('light'),
  medium('medium'),
  heavy('heavy');

  const FlowIntensity(this.jsonValue);
  final String jsonValue;

  static FlowIntensity fromJson(String? value) {
    for (final f in values) {
      if (f.jsonValue == value?.toLowerCase()) return f;
    }
    return FlowIntensity.none;
  }

  bool get isMenstrualFlow =>
      this == FlowIntensity.light ||
      this == FlowIntensity.medium ||
      this == FlowIntensity.heavy;
}

/// Recorded menstrual period span with start date, optional end date
/// (`null` while ongoing), and optional note (P04).
class PeriodRecord {
  const PeriodRecord({
    required this.id,
    required this.startDate,
    this.endDate,
    this.note,
  });

  factory PeriodRecord.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('PeriodRecord.id must not be empty');
    }
    final start = LocalDate.parse(json['start_date'] as String);
    final rawEnd = json['end_date'] as String?;
    final end = rawEnd != null && rawEnd.trim().isNotEmpty
        ? LocalDate.parse(rawEnd)
        : null;
    if (end != null && end.isBefore(start)) {
      throw FormatException(
        'PeriodRecord.end_date ($end) must not precede start_date ($start)',
      );
    }
    return PeriodRecord(
      id: id,
      startDate: start,
      endDate: end,
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final LocalDate startDate;
  final LocalDate? endDate;
  final String? note;

  /// Inclusive duration in days if [endDate] is recorded.
  int? get durationDays =>
      endDate == null ? null : endDate!.differenceInDays(startDate) + 1;

  bool containsDate(LocalDate date, {LocalDate? referenceToday}) {
    if (date.isBefore(startDate)) return false;
    if (endDate != null) return date.isOnOrBefore(endDate!);
    // Ongoing period covers startDate through referenceToday (inclusive),
    // or at minimum startDate itself if referenceToday is omitted.
    final cap = referenceToday != null && referenceToday.isAfter(startDate)
        ? referenceToday
        : startDate;
    return date.isOnOrBefore(cap);
  }

  PeriodRecord copyWith({
    String? id,
    LocalDate? startDate,
    LocalDate? endDate,
    bool clearEndDate = false,
    String? note,
    bool clearNote = false,
  }) {
    return PeriodRecord(
      id: id ?? this.id,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'start_date': startDate.toIsoString(),
        if (endDate != null) 'end_date': endDate!.toIsoString(),
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}

/// Daily cycle journal entry recording bleeding intensity (including spotting)
/// and notes for a specific calendar date (P04).
class PeriodDayLog {
  const PeriodDayLog({
    required this.date,
    required this.flow,
    this.note,
  });

  factory PeriodDayLog.fromJson(Map<String, dynamic> json) {
    final date = LocalDate.parse(json['date'] as String);
    final flow = FlowIntensity.fromJson(json['flow'] as String?);
    return PeriodDayLog(
      date: date,
      flow: flow,
      note: (json['note'] as String?)?.trim(),
    );
  }

  final LocalDate date;
  final FlowIntensity flow;
  final String? note;

  bool get isEmpty =>
      flow == FlowIntensity.none && (note == null || note!.trim().isEmpty);

  PeriodDayLog copyWith({
    LocalDate? date,
    FlowIntensity? flow,
    String? note,
    bool clearNote = false,
  }) {
    return PeriodDayLog(
      date: date ?? this.date,
      flow: flow ?? this.flow,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIsoString(),
        'flow': flow.jsonValue,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}
