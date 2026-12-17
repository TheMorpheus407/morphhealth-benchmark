/// Durchsuchbare Historie über alle vier Bereiche.
library;

import '../model/cycle.dart';
import '../model/diary.dart';
import '../model/hydration.dart';
import '../model/record.dart';
import '../model/settings.dart';
import '../model/symptom.dart';
import '../model/weight.dart';
import '../storage/journal_store.dart';
import '../util/dates.dart';
import '../util/json.dart';

/// Ein Treffer der Historie.
class HistoryHit {
  const HistoryHit({
    required this.record,
    required this.area,
    required this.date,
    required this.title,
    required this.subtitle,
    this.time,
    this.detail,
  });

  final Record record;
  final Area area;
  final LocalDate date;
  final String? time;

  /// Kurzer Titel, z. B. der Lebensmittelname.
  final String title;

  /// Zusatzzeile, z. B. Menge und Kalorien.
  final String subtitle;

  /// Optionaler Freitext (Notiz).
  final String? detail;

  Map<String, Object?> toJson() => <String, Object?>{
        'id': record.id,
        'kind': record.kind.key,
        'area': area.key,
        'date': date.toIso(),
        'time': time,
        'title': title,
        'subtitle': subtitle,
        'detail': detail,
      };
}

/// Suchanfrage der Historie.
class HistoryQuery {
  const HistoryQuery({
    this.text,
    this.areas = const <Area>{},
    this.from,
    this.to,
    this.limit = 200,
    this.offset = 0,
  });

  /// Freitext; mehrere Begriffe müssen alle vorkommen.
  final String? text;

  /// Bereiche; leer bedeutet „alle“.
  final Set<Area> areas;

  final LocalDate? from;
  final LocalDate? to;
  final int limit;
  final int offset;

  bool get hasText => text != null && text!.trim().isNotEmpty;
}

class HistoryService {
  HistoryService({required JournalStore store}) : _store = store;

  final JournalStore _store;

  /// Datensatzarten, die zu einem Bereich gehören.
  static const Map<Area, Set<RecordKind>> kindsByArea = <Area, Set<RecordKind>>{
    Area.nutrition: <RecordKind>{RecordKind.diary, RecordKind.water, RecordKind.caffeine},
    Area.cycle: <RecordKind>{RecordKind.period, RecordKind.bleeding},
    Area.weight: <RecordKind>{RecordKind.weight},
    Area.symptoms: <RecordKind>{RecordKind.symptom},
  };

  /// Alle Treffer (ohne Seitenteilung), absteigend nach Datum.
  List<HistoryHit> searchAll(HistoryQuery query) {
    final terms = query.hasText
        ? query.text!
            .toLowerCase()
            .split(RegExp(r'\s+'))
            .where((term) => term.isNotEmpty)
            .toList()
        : const <String>[];
    final areas = query.areas.isEmpty ? Area.values.toSet() : query.areas;
    final hits = <HistoryHit>[];
    for (final area in areas) {
      for (final kind in kindsByArea[area] ?? const <RecordKind>{}) {
        for (final record in _store.ofKind<Record>(kind)) {
          final hit = _describe(record, area);
          if (hit == null) continue;
          if (query.from != null && hit.date.isBefore(query.from!)) continue;
          if (query.to != null && hit.date.isAfter(query.to!)) continue;
          if (terms.isNotEmpty) {
            final haystack = _searchableText(hit).toLowerCase();
            if (!terms.every(haystack.contains)) continue;
          }
          hits.add(hit);
        }
      }
    }
    hits.sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      if (byDate != 0) return byDate;
      final byTime = (b.time ?? '').compareTo(a.time ?? '');
      if (byTime != 0) return byTime;
      return a.record.id.compareTo(b.record.id);
    });
    return hits;
  }

  /// Treffer mit Seitenteilung.
  List<HistoryHit> search(HistoryQuery query) {
    final all = searchAll(query);
    if (query.offset >= all.length) return const <HistoryHit>[];
    final end = (query.offset + query.limit).clamp(0, all.length);
    return all.sublist(query.offset, end);
  }

  /// Anzahl der Treffer.
  int count(HistoryQuery query) => searchAll(query).length;

  /// Verteilung der Treffer auf die Bereiche.
  Map<Area, int> countsByArea(HistoryQuery query) {
    final result = <Area, int>{for (final area in Area.values) area: 0};
    for (final hit in searchAll(query)) {
      result[hit.area] = (result[hit.area] ?? 0) + 1;
    }
    return result;
  }

  static String _searchableText(HistoryHit hit) {
    final buffer = StringBuffer()
      ..write(hit.title)
      ..write(' ')
      ..write(hit.subtitle)
      ..write(' ')
      ..write(hit.record.kind.key)
      ..write(' ')
      ..write(hit.date.toIso());
    if (hit.time != null) buffer.write(' ${hit.time}');
    if (hit.detail != null) buffer.write(' ${hit.detail}');
    return buffer.toString();
  }

  static HistoryHit? _describe(Record record, Area area) {
    switch (record) {
      case DiaryEntry():
        final parts = <String>[
          _mealLabel(record.meal),
          '${_number(record.quantity)} ${record.unit.key}',
          if (record.nutrients.isNotEmpty)
            '${_number(record.energyKcal)} kcal',
        ];
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          time: record.time,
          title: record.brand == null || record.brand!.isEmpty
              ? record.foodName
              : '${record.foodName} · ${record.brand}',
          subtitle: parts.join(' · '),
          detail: record.note,
        );
      case WaterLog():
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          time: record.time,
          title: 'Wasser',
          subtitle: '${_number(record.amountMl)} ml',
          detail: record.note,
        );
      case CaffeineLog():
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          time: record.time,
          title: record.label ?? 'Koffein',
          subtitle: '${_number(record.amountMg)} mg',
          detail: record.note,
        );
      case WeightEntry():
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          time: record.time,
          title: 'Gewicht',
          subtitle: '${_number(record.enteredValue)} ${record.enteredUnit.key}',
          detail: record.note,
        );
      case SymptomEntry():
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          time: record.time,
          title: record.name,
          subtitle: 'Intensität ${record.intensity}/10',
          detail: record.note,
        );
      case Period():
        final end = record.endDate;
        return HistoryHit(
          record: record,
          area: area,
          date: record.startDate,
          title: 'Periode',
          subtitle: end == null
              ? 'seit ${record.startDate.toIso()} (laufend)'
              : '${record.startDate.toIso()} – ${end.toIso()}',
          detail: record.notes,
        );
      case BleedingDay():
        return HistoryHit(
          record: record,
          area: area,
          date: record.date,
          title: 'Blutung',
          subtitle: record.intensity.key,
          detail: record.notes,
        );
      default:
        return null;
    }
  }

  static String _mealLabel(MealType meal) => switch (meal) {
        MealType.breakfast => 'Frühstück',
        MealType.lunch => 'Mittagessen',
        MealType.dinner => 'Abendessen',
        MealType.snack => 'Snack',
      };

  static String _number(double value) {
    final rounded = roundTo(value, 2);
    if (rounded == rounded.roundToDouble()) return rounded.toStringAsFixed(0);
    return rounded.toStringAsFixed(2);
  }
}
