/// Symptome: Erfassung, Verlauf und Namensvorschläge.
library;

import '../model/record.dart';
import '../model/symptom.dart';
import '../nutrition/calc.dart';
import '../storage/journal_store.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/ids.dart';

class SymptomService {
  SymptomService({required JournalStore store, required Clock clock})
      : _store = store,
        _clock = clock;

  final JournalStore _store;
  final Clock _clock;

  /// Alle Einträge, absteigend nach Datum und Uhrzeit.
  List<SymptomEntry> entries() {
    final result = _store.ofKind<SymptomEntry>(RecordKind.symptom);
    result.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final byTime = (b.time ?? '').compareTo(a.time ?? '');
      if (byTime != 0) return byTime;
      return a.id.compareTo(b.id);
    });
    return result;
  }

  List<SymptomEntry> onDate(LocalDate date) =>
      _store.onDate<SymptomEntry>(RecordKind.symptom, date);

  SymptomEntry? byId(String id) => _store.byId<SymptomEntry>(id);

  /// Bisher verwendete Namen, nach Häufigkeit sortiert.
  List<String> knownNames({int limit = 30}) {
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final entry in _store.ofKind<SymptomEntry>(RecordKind.symptom)) {
      final key = entry.name.toLowerCase();
      counts[key] = (counts[key] ?? 0) + 1;
      display.putIfAbsent(key, () => entry.name);
    }
    final keys = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return keys.take(limit).map((key) => display[key]!).toList(growable: false);
  }

  /// Speichert einen Symptomeintrag.
  Future<SymptomEntry> save({
    String? id,
    required String name,
    required int intensity,
    required LocalDate date,
    String? time,
    bool clearTime = false,
    String? note,
    bool clearNote = false,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Name des Symptoms darf nicht leer sein.',
      );
    }
    if (trimmedName.length > 120) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Name ist zu lang (maximal 120 Zeichen).',
      );
    }
    if (intensity < 0 || intensity > 10) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Intensität muss zwischen 0 und 10 liegen.',
      );
    }
    if (time != null && time.trim().isNotEmpty && !isValidLocalTime(time)) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Ungültige Uhrzeit "$time" (erwartet HH:MM).',
      );
    }
    final existing = id == null ? null : _store.byId<SymptomEntry>(id);
    if (id != null && existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Symptomeintrag $id wurde nicht gefunden.',
      );
    }
    final now = _clock.nowUtc();
    final entry = SymptomEntry(
      id: existing?.id ?? newId(),
      name: trimmedName,
      intensity: intensity,
      date: date,
      time: clearTime
          ? null
          : ((time == null || time.trim().isEmpty) ? existing?.time : time.trim()),
      note: clearNote ? null : _trimOrNull(note) ?? existing?.note,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _store.put(entry);
    return entry;
  }

  Future<void> delete(String id) async {
    await _store.delete(id);
  }

  /// Alle Einträge zu einem Symptomnamen, absteigend nach Datum.
  List<SymptomEntry> byName(String name) {
    final key = name.trim().toLowerCase();
    return entries().where((entry) => entry.name.toLowerCase() == key).toList();
  }

  /// Verlauf eines Symptoms über [days] Tage (höchste Intensität je Tag).
  List<TrendPoint> trend(String name, {int days = 28, LocalDate? end}) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final key = name.trim().toLowerCase();
    final points = <TrendPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final date = last.addDays(-i);
      final entries = onDate(date)
          .where((entry) => entry.name.toLowerCase() == key)
          .toList();
      var max = -1;
      for (final entry in entries) {
        if (entry.intensity > max) max = entry.intensity;
      }
      points.add(TrendPoint(
        date: date,
        value: max < 0 ? null : max.toDouble(),
        knownEntries: entries.length,
        totalEntries: entries.length,
      ));
    }
    return points;
  }

  static String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
