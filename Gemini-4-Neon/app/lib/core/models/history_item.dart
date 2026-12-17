import 'local_date.dart';
import 'user_preferences.dart';

enum HistoryItemKind {
  meal,
  water,
  caffeine,
  period,
  periodDayLog,
  weight,
  symptom,
}

/// Unified entry projection used by the cross-domain searchable history (P06).
class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.module,
    required this.kind,
    required this.date,
    required this.sortKey,
    required this.title,
    this.subtitle,
    this.note,
    required this.searchableText,
  });

  final String id;
  final HealthModule module;
  final HistoryItemKind kind;
  final LocalDate date;

  /// Lexicographically sortable timestamp/date string (descending newest first).
  final String sortKey;
  final String title;
  final String? subtitle;
  final String? note;

  /// Pre-lowercased concatenated text for fast linear scans over 10,000+ entries.
  final String searchableText;
}

class HistoryFilter {
  const HistoryFilter({
    this.fromDate,
    this.toDate,
    this.modules = const {
      HealthModule.nutrition,
      HealthModule.cycle,
      HealthModule.weight,
      HealthModule.symptoms,
    },
    this.query = '',
  });

  final LocalDate? fromDate;
  final LocalDate? toDate;
  final Set<HealthModule> modules;
  final String query;

  HistoryFilter copyWith({
    LocalDate? fromDate,
    bool clearFromDate = false,
    LocalDate? toDate,
    bool clearToDate = false,
    Set<HealthModule>? modules,
    String? query,
  }) {
    return HistoryFilter(
      fromDate: clearFromDate ? null : (fromDate ?? this.fromDate),
      toDate: clearToDate ? null : (toDate ?? this.toDate),
      modules: modules ?? this.modules,
      query: query ?? this.query,
    );
  }
}
