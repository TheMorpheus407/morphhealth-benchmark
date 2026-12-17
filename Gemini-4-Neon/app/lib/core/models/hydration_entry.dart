import 'local_date.dart';

/// Water intake entry belonging directly to the nutrition diary (P02, P03).
class WaterEntry {
  const WaterEntry({
    required this.id,
    required this.amountMl,
    required this.localDate,
    required this.timestamp,
    this.note,
  });

  factory WaterEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('WaterEntry.id must not be empty');
    }
    final raw = json['amount_ml'];
    if (raw is! num || !raw.isFinite || raw <= 0) {
      throw FormatException('WaterEntry.amount_ml must be positive: $raw');
    }
    final localDate = LocalDate.parse(json['local_date'] as String);
    final timestamp = (json['timestamp'] as String?)?.trim() ?? '';
    if (timestamp.isEmpty) {
      throw const FormatException('WaterEntry.timestamp must not be empty');
    }
    return WaterEntry(
      id: id,
      amountMl: raw.round(),
      localDate: localDate,
      timestamp: timestamp,
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final int amountMl;
  final LocalDate localDate;
  final String timestamp;
  final String? note;

  WaterEntry copyWith({
    String? id,
    int? amountMl,
    LocalDate? localDate,
    String? timestamp,
    String? note,
    bool clearNote = false,
  }) {
    return WaterEntry(
      id: id ?? this.id,
      amountMl: amountMl ?? this.amountMl,
      localDate: localDate ?? this.localDate,
      timestamp: timestamp ?? this.timestamp,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount_ml': amountMl,
        'local_date': localDate.toIsoString(),
        'timestamp': timestamp,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}

/// Standalone caffeine intake entry in the nutrition diary (P02, P03).
/// Combined with meal caffeine for daily totals.
class CaffeineEntry {
  const CaffeineEntry({
    required this.id,
    required this.amountMg,
    required this.localDate,
    required this.timestamp,
    this.label,
    this.note,
  });

  factory CaffeineEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('CaffeineEntry.id must not be empty');
    }
    final raw = json['amount_mg'];
    if (raw is! num || !raw.isFinite || raw <= 0) {
      throw FormatException('CaffeineEntry.amount_mg must be positive: $raw');
    }
    final localDate = LocalDate.parse(json['local_date'] as String);
    final timestamp = (json['timestamp'] as String?)?.trim() ?? '';
    if (timestamp.isEmpty) {
      throw const FormatException('CaffeineEntry.timestamp must not be empty');
    }
    return CaffeineEntry(
      id: id,
      amountMg: raw.toDouble(),
      localDate: localDate,
      timestamp: timestamp,
      label: (json['label'] as String?)?.trim(),
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final double amountMg;
  final LocalDate localDate;
  final String timestamp;
  final String? label;
  final String? note;

  CaffeineEntry copyWith({
    String? id,
    double? amountMg,
    LocalDate? localDate,
    String? timestamp,
    String? label,
    bool clearLabel = false,
    String? note,
    bool clearNote = false,
  }) {
    return CaffeineEntry(
      id: id ?? this.id,
      amountMg: amountMg ?? this.amountMg,
      localDate: localDate ?? this.localDate,
      timestamp: timestamp ?? this.timestamp,
      label: clearLabel ? null : (label ?? this.label),
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount_mg': amountMg,
        'local_date': localDate.toIsoString(),
        'timestamp': timestamp,
        if (label != null && label!.isNotEmpty) 'label': label,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}
