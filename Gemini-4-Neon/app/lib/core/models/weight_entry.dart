import 'local_date.dart';

enum WeightUnit {
  kg('kg'),
  lb('lb');

  const WeightUnit(this.jsonValue);
  final String jsonValue;

  static const double lbPerKg = 2.20462262185;

  static WeightUnit fromJson(String? value) {
    if (value?.toLowerCase() == 'lb') return WeightUnit.lb;
    return WeightUnit.kg;
  }

  double fromKg(double kg) => this == WeightUnit.kg ? kg : kg * lbPerKg;
  double toKg(double value) => this == WeightUnit.kg ? value : value / lbPerKg;
}

/// Weight measurement for a chosen calendar date, stored canonically in kg (P05).
class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.date,
    required this.weightKg,
    this.note,
  });

  factory WeightEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('WeightEntry.id must not be empty');
    }
    final date = LocalDate.parse(json['date'] as String);
    final raw = json['weight_kg'];
    if (raw is! num || !raw.isFinite || raw <= 0 || raw > 700) {
      throw FormatException('WeightEntry.weight_kg out of range: $raw');
    }
    return WeightEntry(
      id: id,
      date: date,
      weightKg: raw.toDouble(),
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final LocalDate date;
  final double weightKg;
  final String? note;

  double valueIn(WeightUnit unit) => unit.fromKg(weightKg);

  WeightEntry copyWith({
    String? id,
    LocalDate? date,
    double? weightKg,
    String? note,
    bool clearNote = false,
  }) {
    return WeightEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      weightKg: weightKg ?? this.weightKg,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIsoString(),
        'weight_kg': (weightKg * 1000).roundToDouble() / 1000,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}
