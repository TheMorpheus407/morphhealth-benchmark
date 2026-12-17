import 'dart:math' as math;

import 'core.dart';

String flowName(String flow, bool en) => switch (flow) {
  'spotting' => 'Spotting',
  'light' => en ? 'Light' : 'Leicht',
  'medium' => en ? 'Medium' : 'Mittel',
  'heavy' => en ? 'Heavy' : 'Stark',
  _ => throw const FormatException('invalid_flow'),
};

String periodFlow(Json period, String date) =>
    period['flows']?[date] ?? period['flow'];

// Intervals are civil days. Do not lose one day when the clocks change.
DateTime _utc(String day) => DateTime.parse('${day}T00:00:00Z');

int calendarDays(String from, String to) =>
    _utc(to).difference(_utc(from)).inDays;

String _offset(String date, int days) =>
    iso(_utc(date).add(Duration(days: days)));

/// An initial spotting day is not counted as the start of the cycle.
/// Never read later bleeding observations when forecasting as of [on].
String? _firstBleedingDay(Json entry, String on) {
  final String? end = entry['end'];
  final stop = end == null || end.compareTo(on) > 0 ? on : end;
  String day = entry['date'];
  if (entry['flow'] == 'spotting') {
    String? first;
    final Json overrides = entry['flows'] ?? <String, dynamic>{};
    for (final item in overrides.entries) {
      if (item.value != 'spotting' &&
          item.key.compareTo(stop) <= 0 &&
          (first == null || item.key.compareTo(first) < 0)) {
        first = item.key;
      }
    }
    return first;
  }
  // With ordinary flow only the leading overrides can affect the start.
  while (periodFlow(entry, day) == 'spotting') {
    if (day == stop) return null;
    day = _offset(day, 1);
  }
  return day;
}

double _median(List<num> values) {
  final ordered = [...values]..sort();
  return (ordered[(ordered.length - 1) ~/ 2] + ordered[ordered.length ~/ 2]) /
      2;
}

/// Locally robust against isolated short intervals or gaps, while allowing
/// repeated, similar changes to become part of the personal baseline.
List<int> _isolated(List<int> lengths) {
  if (lengths.length < 3) return [];
  final center = _median(lengths);
  final mad = _median([for (final n in lengths) (n - center).abs()]);
  final threshold = math.max(7, 4 * mad);
  return [
    for (int i = 0; i < lengths.length; i++)
      if ((lengths[i] - center).abs() > threshold &&
          (i == 0 || (lengths[i] - lengths[i - 1]).abs() > 3) &&
          (i == lengths.length - 1 || (lengths[i] - lengths[i + 1]).abs() > 3))
        i,
  ];
}

int _direction(List<int> sample) {
  if (sample.length < 4) return 0;
  final last = sample.sublist(sample.length - 4);
  final change = last.last - last.first;
  if (change.abs() < 4) return 0;
  for (int i = 1; i < last.length; i++) {
    if ((last[i] - last[i - 1]).sign != change.sign) return 0;
  }
  return change.sign;
}

/// Recomputed on every call. No fabricated starts after a long logging gap.
/// The caller handles the diary-only setting.
Json forecast(List<Json> entries, String on) {
  final starts = <String>[];
  int spotting = 0;
  for (final e in entries) {
    if (e['kind'] != 'period' || (e['date'] as String).compareTo(on) > 0) {
      continue;
    }
    final start = _firstBleedingDay(e, on);
    if (start == null) {
      spotting++;
    } else {
      starts.add(start);
    }
  }
  starts.sort();
  final anchor = starts.lastOrNull;
  final lengths = [
    for (int i = math.max(1, starts.length - 12); i < starts.length; i++)
      calendarDays(starts[i - 1], starts[i]),
  ];
  final excluded = _isolated(lengths);
  final result = <String, dynamic>{
    'on': on,
    'status': 'insufficient',
    'start_count': starts.length,
    'last_start': anchor,
    'cycle_day': anchor == null ? null : calendarDays(anchor, on) + 1,
    'spotting_only': spotting,
    'intervals': lengths,
    'excluded_indices': excluded,
    'length_days': null,
    'trend': 'none',
    'quality': 'none',
    'expected': null,
    'earliest': null,
    'latest': null,
  };
  if (lengths.isEmpty || anchor == null) {
    result['explanation'] = {
      'de': anchor == null
          ? 'Für eine erste Schätzung fehlen zwei Periodenanfänge. Reines Spotting zählt nicht als Beginn.'
          : 'Ein Periodenanfang ist erfasst. Nach dem nächsten Beginn ist eine erste Schätzung möglich. Reines Spotting zählt nicht als Beginn.',
      'en': anchor == null
          ? 'A first estimate needs two period starts. Spotting alone does not count as a start.'
          : 'One period start is recorded. A first estimate will be available after the next start. Spotting alone does not count as a start.',
    };
    return result;
  }

  final sample = [
    for (int i = 0; i < lengths.length; i++)
      if (!excluded.contains(i)) lengths[i],
  ];
  // Exponential weighting forgets old observations gradually. When a clear
  // trend is present, move the estimate toward the latest observed length.
  double sum = 0;
  double weight = 0;
  for (final n in sample) {
    sum = 0.7 * sum + n;
    weight = 0.7 * weight + 1;
  }
  final recentCut = lengths.length - 4;
  final direction = excluded.any((i) => i >= recentCut)
      ? 0
      : _direction(sample);
  final mean = sum / weight;
  final length = (direction == 0 ? mean : mean * .2 + sample.last * .8).round();
  final deviations = [for (final n in sample) (n - length).abs()]..sort();
  final spread = deviations[(deviations.length * .8).ceil() - 1];
  final floor = switch (sample.length) {
    1 => 5,
    2 => 4,
    3 => 3,
    _ => 2,
  };
  final margin = math.max(floor, spread + 1) + (excluded.isEmpty ? 0 : 1);
  final expected = _offset(anchor, length);
  final earliest = _offset(anchor, math.max(1, length - margin));
  final latest = _offset(anchor, length + margin);
  final status = on.compareTo(latest) > 0
      ? 'elapsed'
      : on.compareTo(earliest) < 0
      ? 'upcoming'
      : 'window';
  final quality = sample.length < 3
      ? 'preliminary'
      : margin > 4
      ? 'variable'
      : 'stable';
  final trend = switch (direction) {
    1 => 'longer',
    -1 => 'shorter',
    _ => 'none',
  };
  result.addAll({
    'status': status,
    'quality': quality,
    'trend': trend,
    'length_days': length,
    'expected': expected,
    'earliest': earliest,
    'latest': latest,
  });
  result['explanation'] = {
    'de': _explain(result, false),
    'en': _explain(result, true),
  };
  return result;
}

String _explain(Json r, bool en) {
  final int n = (r['intervals'] as List).length;
  final int skipped = (r['excluded_indices'] as List).length;
  final int days = r['length_days'];
  final length = en
      ? (days == 1 ? 'one day' : '$days days')
      : (days == 1 ? 'ein Tag' : '$days Tage');
  final String trend = r['trend'];
  final elapsed = r['status'] == 'elapsed';
  return [
    if (elapsed)
      en
          ? 'The estimate has passed. A new start is needed to update it.'
          : 'Das geschätzte Zeitfenster ist vorbei. Für die nächste Schätzung fehlt ein neuer Beginn.',
    if (n == 1)
      en
          ? 'Only one interval of $length is known. This is a rough guide.'
          : 'Bisher ist nur ein Abstand bekannt (${days == 1 ? '1 Tag' : length}). Das ist eine erste, grobe Orientierung.'
    else
      en
          ? 'Based on ${n - skipped} of the last $n intervals between period starts, your estimate is $length. Recent intervals carry more weight.'
          : 'Deine Schätzung von ${days == 1 ? "einem Tag" : "$days Tagen"} beruht auf ${n - skipped} der letzten $n Abstände zwischen Periodenanfängen. Jüngere Abstände zählen stärker.',
    if (skipped > 0)
      en
          ? 'Unusually short or long individual intervals were left out ($skipped).'
          : 'Einzelne ungewöhnlich kurze oder lange Abstände wurden ausgelassen ($skipped).',
    if (trend == 'longer')
      en
          ? 'The last four intervals grew longer, so the latest one counts more.'
          : 'Die letzten vier Abstände wurden länger. Deshalb zählt der letzte besonders stark.',
    if (trend == 'shorter')
      en
          ? 'The last four intervals grew shorter, so the latest one counts more.'
          : 'Die letzten vier Abstände wurden kürzer. Deshalb zählt der letzte besonders stark.',
    en
        ? 'The first day of bleeding beyond spotting marks a start. With less data or more variation, the planning window is wider. The actual start may fall outside it.'
        : 'Ein Beginn zählt ab der ersten Blutung über Spotting hinaus. Wenige Daten oder größere Schwankungen erweitern den Planungszeitraum. Der tatsächliche Beginn kann außerhalb liegen.',
  ].join(' ');
}
