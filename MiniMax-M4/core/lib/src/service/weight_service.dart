/// Gewichtseinträge und Verlauf.
library;

import '../model/record.dart';
import '../model/weight.dart';
import '../nutrition/calc.dart';
import '../storage/journal_store.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/ids.dart';
import '../util/json.dart';

class WeightService {
  WeightService({required JournalStore store, required Clock clock})
      : _store = store,
        _clock = clock;

  final JournalStore _store;
  final Clock _clock;

  /// Alle Einträge, aufsteigend nach Datum.
  List<WeightEntry> entries() {
    final result = _store.ofKind<WeightEntry>(RecordKind.weight);
    result.sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      if (byDate != 0) return byDate;
      return a.id.compareTo(b.id);
    });
    return result;
  }

  WeightEntry? onDate(LocalDate date) {
    final entries = _store.onDate<WeightEntry>(RecordKind.weight, date);
    return entries.isEmpty ? null : entries.first;
  }

  WeightEntry? byId(String id) => _store.byId<WeightEntry>(id);

  /// Jüngster Eintrag oder `null`.
  WeightEntry? latest() {
    final all = entries();
    return all.isEmpty ? null : all.last;
  }

  /// Speichert einen Eintrag. Pro Datum gibt es höchstens einen Eintrag.
  Future<WeightEntry> save({
    String? id,
    required LocalDate date,
    String? time,
    required double value,
    required WeightUnit unit,
    String? note,
    bool clearNote = false,
  }) async {
    final existing = id == null ? null : _store.byId<WeightEntry>(id);
    if (id != null && existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Gewichtseintrag $id wurde nicht gefunden.',
      );
    }
    final sameDay = onDate(date);
    if (sameDay != null && sameDay.id != existing?.id) {
      throw MorphHealthException(
        ErrorCodes.duplicate,
        'Für den ${date.toIso()} existiert bereits ein Gewichtseintrag.',
        details: <String, Object?>{'existing_id': sameDay.id},
      );
    }
    if (!value.isFinite || value <= 0 || value > 1500) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Gewicht muss zwischen 0 und 1500 liegen.',
      );
    }
    if (time != null && time.trim().isNotEmpty && !isValidLocalTime(time)) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Ungültige Uhrzeit "$time" (erwartet HH:MM).',
      );
    }
    final now = _clock.nowUtc();
    final entry = WeightEntry.fromInput(
      id: existing?.id ?? newId(),
      date: date,
      time: (time == null || time.trim().isEmpty) ? null : time.trim(),
      value: value,
      unit: unit,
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

  /// Verlauf über [days] Tage bis einschließlich [end] (letzter bekannter
  /// Wert je Tag).
  List<TrendPoint> trend({int days = 28, LocalDate? end}) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final points = <TrendPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final date = last.addDays(-i);
      final entry = onDate(date);
      points.add(TrendPoint(
        date: date,
        value: entry == null ? null : roundTo(entry.kg, 3),
        knownEntries: entry == null ? 0 : 1,
        totalEntries: entry == null ? 0 : 1,
      ));
    }
    return points;
  }

  /// Veränderung in Kilogramm innerhalb der letzten [days] Tage oder `null`.
  double? changeOverDays(int days, {LocalDate? end}) {
    final last = end ?? LocalDate.fromDateTime(_clock.now());
    final from = last.addDays(-(days - 1));
    final inWindow = entries()
        .where((entry) => entry.date.isBetweenInclusive(from, last))
        .toList();
    if (inWindow.length < 2) return null;
    return roundTo(inWindow.last.kg - inWindow.first.kg, 3);
  }

  static String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
