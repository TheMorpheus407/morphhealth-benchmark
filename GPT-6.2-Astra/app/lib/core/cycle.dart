/// Calendar dates are compared in UTC so that a change of daylight saving time
/// cannot turn a 28-day cycle into a 27-day cycle.
DateTime cycleDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
    throw const FormatException('Invalid calendar date');
  }
  final result = DateTime.tryParse('${value}T00:00:00Z');
  if (result == null || result.year < 1 || cycleDayKey(result) != value) {
    throw const FormatException('Invalid calendar date');
  }
  return result;
}

String cycleDayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

/// Uses the most recent six observed start-to-start intervals. The range
/// describes those observations, without assigning probabilities to them.
Map<String, dynamic> cycleForecast(Map<String, dynamic> document, String on) {
  final considered = cycleDate(on);
  final enabled = document['settings']?['forecastEnabled'] != false;
  final result = <String, dynamic>{
    'on': on,
    'status': enabled ? 'insufficient_history' : 'disabled',
    'last_start': null,
    'intervals_days': <int>[],
    'median_days': null,
    'expected_start': null,
    'range_start': null,
    'range_end': null,
  };
  if (!enabled) return result;
  final starts = <String>{};
  for (final period in document['periods'] as List? ?? const []) {
    final start = period['date'] as String;
    if (period['flow'] != 'spotting' && start.compareTo(on) <= 0) {
      starts.add(start);
    }
  }
  final sorted = starts.toList()..sort();
  if (sorted.isEmpty) return result;
  final last = cycleDate(sorted.last);
  result['last_start'] = sorted.last;
  if (sorted.length < 2) return result;
  final intervals = <int>[];
  final begin = sorted.length > 7 ? sorted.length - 6 : 1;
  for (var i = begin; i < sorted.length; i++) {
    intervals.add(
      cycleDate(sorted[i]).difference(cycleDate(sorted[i - 1])).inDays,
    );
  }
  final lengths = [...intervals]..sort();
  final midpoint = lengths.length ~/ 2;
  final median = lengths.length.isOdd
      ? lengths[midpoint]
      : ((lengths[midpoint - 1] + lengths[midpoint]) / 2).round();
  final earliest = last.add(Duration(days: lengths.first));
  final latest = last.add(Duration(days: lengths.last));
  if (latest.year > 9999) {
    result.addAll({
      'status': 'outside_calendar',
      'intervals_days': intervals,
      'median_days': median,
    });
    return result;
  }
  result.addAll({
    'status': considered.isAfter(latest) ? 'past_window' : 'estimated',
    'intervals_days': intervals,
    'median_days': median,
    'expected_start': cycleDayKey(last.add(Duration(days: median))),
    'range_start': cycleDayKey(earliest),
    'range_end': cycleDayKey(latest),
  });
  return result;
}
