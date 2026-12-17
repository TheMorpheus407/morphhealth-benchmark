/// Übersetzung zwischen Datensätzen und ihren JSON-Darstellungen.
library;

import '../model/cycle.dart';
import '../model/diary.dart';
import '../model/food.dart';
import '../model/hydration.dart';
import '../model/record.dart';
import '../model/settings.dart';
import '../model/symptom.dart';
import '../model/weight.dart';
import '../util/errors.dart';
import '../util/json.dart';

/// Erzeugt einen Datensatz der Art [kind] aus seiner JSON-Darstellung.
Record recordFromJson(RecordKind kind, Map<String, Object?> json) {
  switch (kind) {
    case RecordKind.food:
      return FoodItem.fromJson(json);
    case RecordKind.diary:
      return DiaryEntry.fromJson(json);
    case RecordKind.water:
      return WaterLog.fromJson(json);
    case RecordKind.caffeine:
      return CaffeineLog.fromJson(json);
    case RecordKind.period:
      return Period.fromJson(json);
    case RecordKind.bleeding:
      return BleedingDay.fromJson(json);
    case RecordKind.weight:
      return WeightEntry.fromJson(json);
    case RecordKind.symptom:
      return SymptomEntry.fromJson(json);
    case RecordKind.settings:
      return AppSettings.fromJson(json);
  }
}

/// Datensatzarten, die einem Kalendertag zugeordnet sind.
const Set<RecordKind> kDateIndexedKinds = <RecordKind>{
  RecordKind.diary,
  RecordKind.water,
  RecordKind.caffeine,
  RecordKind.bleeding,
  RecordKind.weight,
  RecordKind.symptom,
};

/// Kalendertag eines Datensatzes oder `null`, wenn er tagesunabhängig ist.
String? dateKeyOf(Record record) {
  switch (record) {
    case DiaryEntry():
      return record.date.toIso();
    case WaterLog():
      return record.date.toIso();
    case CaffeineLog():
      return record.date.toIso();
    case BleedingDay():
      return record.date.toIso();
    case WeightEntry():
      return record.date.toIso();
    case SymptomEntry():
      return record.date.toIso();
    default:
      return null;
  }
}

/// Uhrzeit eines Datensatzes für die Sortierung innerhalb eines Tages.
String timeKeyOf(Record record) {
  switch (record) {
    case DiaryEntry():
      return record.time ?? '';
    case WaterLog():
      return record.time ?? '';
    case CaffeineLog():
      return record.time ?? '';
    case WeightEntry():
      return record.time ?? '';
    case SymptomEntry():
      return record.time ?? '';
    default:
      return '';
  }
}

/// Stabile Sortierung: Datum, Uhrzeit, Kennung.
int compareRecords(Record a, Record b) {
  final dateA = dateKeyOf(a);
  final dateB = dateKeyOf(b);
  if (dateA != null && dateB != null && dateA != dateB) {
    return dateA.compareTo(dateB);
  }
  final timeA = timeKeyOf(a);
  final timeB = timeKeyOf(b);
  if (timeA != timeB) return timeA.compareTo(timeB);
  return a.id.compareTo(b.id);
}

/// Wirft einen Fehler, wenn [json] kein Objekt ist.
Map<String, Object?> requireJsonObject(Object? json, String context) {
  final map = readMap(json);
  if (map == null) {
    throw MorphHealthException(
      ErrorCodes.storageError,
      'Ungültige Nutzlast in $context: kein JSON-Objekt.',
    );
  }
  return map;
}
