import 'local_date.dart';

/// Free-text symptom entry with intensity 0..10, timestamp, date, and optional note (P05).
class SymptomEntry {
  const SymptomEntry({
    required this.id,
    required this.name,
    required this.intensity,
    required this.localDate,
    required this.timestamp,
    this.note,
  });

  factory SymptomEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('SymptomEntry.id must not be empty');
    }
    final name = (json['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      throw const FormatException('SymptomEntry.name must not be empty');
    }
    final rawIntensity = json['intensity'];
    if (rawIntensity is! num || rawIntensity < 0 || rawIntensity > 10) {
      throw FormatException(
        'SymptomEntry.intensity must be 0..10: $rawIntensity',
      );
    }
    final localDate = LocalDate.parse(json['local_date'] as String);
    final timestamp = (json['timestamp'] as String?)?.trim() ?? '';
    if (timestamp.isEmpty) {
      throw const FormatException('SymptomEntry.timestamp must not be empty');
    }
    return SymptomEntry(
      id: id,
      name: name,
      intensity: rawIntensity.round(),
      localDate: localDate,
      timestamp: timestamp,
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final String name;
  final int intensity;
  final LocalDate localDate;
  final String timestamp;
  final String? note;

  SymptomEntry copyWith({
    String? id,
    String? name,
    int? intensity,
    LocalDate? localDate,
    String? timestamp,
    String? note,
    bool clearNote = false,
  }) {
    return SymptomEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      intensity: intensity ?? this.intensity,
      localDate: localDate ?? this.localDate,
      timestamp: timestamp ?? this.timestamp,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'intensity': intensity,
        'local_date': localDate.toIsoString(),
        'timestamp': timestamp,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}
