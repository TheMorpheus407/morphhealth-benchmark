/// Gemeinsame Basis aller gespeicherten Datensätze.
library;

import '../util/dates.dart';
import '../util/errors.dart';
import '../util/json.dart';

/// Art eines Datensatzes. Die Art steht ausschließlich im verschlüsselten
/// Nutzlastbereich des Journals, nie in dessen Klartext-Kopfzeilen.
enum RecordKind {
  food('food'),
  diary('diary'),
  water('water'),
  caffeine('caffeine'),
  period('period'),
  bleeding('bleeding'),
  weight('weight'),
  symptom('symptom'),
  settings('settings');

  const RecordKind(this.key);

  final String key;

  static RecordKind? fromKey(String key) {
    for (final kind in RecordKind.values) {
      if (kind.key == key) return kind;
    }
    return null;
  }
}

/// Ein gespeicherter Datensatz.
abstract class Record {
  const Record();

  String get id;

  RecordKind get kind;

  /// JSON-Darstellung für Journal und Export.
  Map<String, Object?> toJson();
}

/// Hilfsfunktionen für Zeitstempel-Felder.
abstract final class RecordTimestamps {
  static DateTime readCreated(Map<String, Object?> json) =>
      tryParseInstant(readString(json['created_at']) ?? '') ?? DateTime.utc(1970);

  static DateTime readUpdated(Map<String, Object?> json) =>
      tryParseInstant(readString(json['updated_at']) ?? '') ?? readCreated(json);

  static Map<String, Object?> write(DateTime createdAt, DateTime updatedAt) =>
      <String, Object?>{
        'created_at': formatInstantUtc(createdAt),
        'updated_at': formatInstantUtc(updatedAt),
      };
}

/// Wirft [MorphHealthException], wenn ein Pflichtfeld fehlt oder ungültig ist.
Never invalid(String message, {Map<String, Object?>? details}) {
  throw MorphHealthException(ErrorCodes.invalidInput, message, details: details);
}

/// Liest ein Pflichtfeld als nichtleeren String.
String requireString(Map<String, Object?> json, String field, {int maxLength = 500}) {
  final value = readString(json[field]);
  if (value == null || value.trim().isEmpty) {
    invalid('Pflichtfeld "$field" fehlt oder ist leer.');
  }
  final trimmed = value.trim();
  if (trimmed.length > maxLength) {
    invalid('Feld "$field" ist länger als $maxLength Zeichen.');
  }
  return trimmed;
}

/// Liest ein optionales Textfeld.
String? optionalString(Map<String, Object?> json, String field, {int maxLength = 2000}) {
  final value = readString(json[field]);
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.length > maxLength) {
    invalid('Feld "$field" ist länger als $maxLength Zeichen.');
  }
  return trimmed;
}

/// Liest ein Pflichtfeld als nichtnegative Zahl.
double requireNonNegative(Map<String, Object?> json, String field) {
  final value = readDouble(json[field]);
  if (value == null || value < 0 || !value.isFinite) {
    invalid('Feld "$field" muss eine nichtnegative Zahl sein.');
  }
  return value;
}

/// Liest ein optionales nichtnegatives Zahlenfeld.
double? optionalNonNegative(Map<String, Object?> json, String field) {
  if (json[field] == null) return null;
  final value = readDouble(json[field]);
  if (value == null || value < 0 || !value.isFinite) {
    invalid('Feld "$field" muss eine nichtnegative Zahl sein.');
  }
  return value;
}

/// Liest ein Pflichtfeld als Datum `YYYY-MM-DD`.
LocalDate requireDate(Map<String, Object?> json, String field) {
  final value = readString(json[field]);
  final parsed = value == null ? null : LocalDate.tryParse(value);
  if (parsed == null) {
    invalid('Feld "$field" muss ein Datum im Format YYYY-MM-DD sein.');
  }
  return parsed;
}

/// Liest ein optionales Datumsfeld.
LocalDate? optionalDate(Map<String, Object?> json, String field) {
  final value = readString(json[field]);
  if (value == null || value.trim().isEmpty) return null;
  return requireDate(json, field);
}

/// Liest ein optionales Zeitfeld `HH:MM`.
String? optionalTime(Map<String, Object?> json, String field) {
  final value = readString(json[field]);
  if (value == null || value.trim().isEmpty) return null;
  if (!isValidLocalTime(value)) {
    invalid('Feld "$field" muss eine Uhrzeit im Format HH:MM sein.');
  }
  return value.trim();
}

/// Liest ein Aufzählungsfeld.
T requireEnum<T>(Map<String, Object?> json, String field, List<T> values, String Function(T) keyOf) {
  final raw = readString(json[field]);
  if (raw == null) {
    invalid('Pflichtfeld "$field" fehlt.');
  }
  for (final value in values) {
    if (keyOf(value) == raw) return value;
  }
  invalid('Feld "$field" hat den unbekannten Wert "$raw".');
}
