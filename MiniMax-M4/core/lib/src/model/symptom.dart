/// Symptomeinträge.
library;

import '../util/dates.dart';
import '../util/json.dart';
import 'record.dart';

/// Ein Symptom mit frei wählbarem Namen und Intensität 0–10.
class SymptomEntry implements Record {
  const SymptomEntry({
    required this.id,
    required this.name,
    required this.intensity,
    required this.date,
    this.time,
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SymptomEntry.fromJson(Map<String, Object?> json) {
    final intensity = readInt(json['intensity']);
    if (intensity == null || intensity < 0 || intensity > 10) {
      invalid('Feld "intensity" muss eine ganze Zahl von 0 bis 10 sein.');
    }
    return SymptomEntry(
      id: requireString(json, 'id', maxLength: 80),
      name: requireString(json, 'name', maxLength: 120),
      intensity: intensity,
      date: requireDate(json, 'date'),
      time: optionalTime(json, 'time'),
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  /// Frei gewählter Name des Symptoms.
  final String name;

  /// Intensität von 0 (nicht vorhanden) bis 10 (sehr stark).
  final int intensity;

  final LocalDate date;
  final String? time;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.symptom;

  SymptomEntry copyWith({
    String? id,
    String? name,
    int? intensity,
    LocalDate? date,
    String? time,
    bool clearTime = false,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SymptomEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      intensity: intensity ?? this.intensity,
      date: date ?? this.date,
      time: clearTime ? null : (time ?? this.time),
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        'intensity': intensity,
        'date': date.toIso(),
        if (time != null) 'time': time,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };
}
