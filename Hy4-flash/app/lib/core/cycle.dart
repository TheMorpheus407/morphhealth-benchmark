import 'model.dart';

DateTime parseDay(String day) {
  final parsed = DateTime.tryParse('${day.substring(0, 10)}T00:00:00Z');
  return parsed?.toUtc() ??
      DateTime.utc(1970, 1, 1);
}

int daysBetween(String from, String to) =>
    parseDay(to).difference(parseDay(from)).inDays;

String addDays(String day, int amount) =>
    dateKey(parseDay(day).add(Duration(days: amount)));

bool isPeriodDay(String day, List<PeriodEntry> periods) {
  for (final period in periods) {
    if (period.start.isEmpty) continue;
    final end = period.end ?? period.start;
    if (day.compareTo(period.start) >= 0 && day.compareTo(end) <= 0) return true;
  }
  return false;
}

class CycleAssessment {
  final String on;
  final int recordedPeriods;
  final int recordedCycles;
  final double averageCycleDays;
  final double averagePeriodDays;
  final double variabilityDays;
  final String? lastStart;
  final String? predictedStart;
  final String? windowStart;
  final String? windowEnd;
  final int? dayOfCycle;
  final int? daysUntilNext;
  final String phase;
  final String confidence;
  final String explanationDe;
  final String explanationEn;

  const CycleAssessment({
    required this.on,
    required this.recordedPeriods,
    required this.recordedCycles,
    required this.averageCycleDays,
    required this.averagePeriodDays,
    required this.variabilityDays,
    this.lastStart,
    this.predictedStart,
    this.windowStart,
    this.windowEnd,
    this.dayOfCycle,
    this.daysUntilNext,
    required this.phase,
    required this.confidence,
    required this.explanationDe,
    required this.explanationEn,
  });

  Map<String, Object?> toJson() => {
        'on': on,
        'recorded_periods': recordedPeriods,
        'recorded_cycles': recordedCycles,
        'average_cycle_days': (averageCycleDays * 10).round() / 10,
        'average_period_days': (averagePeriodDays * 10).round() / 10,
        'variability_days': (variabilityDays * 10).round() / 10,
        'last_start': lastStart,
        'predicted_start': predictedStart,
        'window_start': windowStart,
        'window_end': windowEnd,
        'day_of_cycle': dayOfCycle,
        'days_until_next': daysUntilNext,
        'phase': phase,
        'confidence': confidence,
        'explanation_de': explanationDe,
        'explanation_en': explanationEn,
        'method': 'personal_history_average',
        'disclaimer': 'Persönliche Dokumentation, keine medizinische Aussage. '
            'Personal documentation, not a medical statement.',
      };
}

CycleAssessment assessCycle(List<PeriodEntry> periods, String on) {
  final relevant = periods
      .where((p) => p.start.isNotEmpty && p.start.compareTo(on) <= 0)
      .toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  if (relevant.isEmpty) {
    return CycleAssessment(
      on: on,
      recordedPeriods: 0,
      recordedCycles: 0,
      averageCycleDays: 28,
      averagePeriodDays: 5,
      variabilityDays: 0,
      phase: 'unknown',
      confidence: 'none',
      explanationDe: 'Es sind noch keine Perioden aufgezeichnet. Sobald mindestens '
          'zwei Beginne erfasst sind, kann MorphHealth aus deiner eigenen Historie '
          'eine persönliche Einschätzung ableiten.',
      explanationEn: 'No periods have been recorded yet. Once at least two starts '
          'are logged, MorphHealth can derive a personal estimate from your own history.',
    );
  }

  final lengths = <int>[];
  for (var i = 1; i < relevant.length; i++) {
    final length = daysBetween(relevant[i - 1].start, relevant[i].start);
    if (length >= 15 && length <= 60) lengths.add(length);
  }

  final periodLengths = relevant
      .where((p) => p.end != null && p.end!.isNotEmpty)
      .map((p) => daysBetween(p.start, p.end!) + 1)
      .where((length) => length >= 1 && length <= 15)
      .toList();

  final averageCycle = lengths.isEmpty
      ? 28.0
      : lengths.reduce((a, b) => a + b) / lengths.length;
  final averagePeriod = periodLengths.isEmpty
      ? 5.0
      : periodLengths.reduce((a, b) => a + b) / periodLengths.length;

  double variability = 0;
  if (lengths.length >= 2) {
    final mean = averageCycle;
    final variance = lengths.fold<double>(
        0, (sum, value) => sum + (value - mean) * (value - mean));
    variability = _sqrt(variance / lengths.length);
  }

  final last = relevant.last;
  final dayOfCycle = daysBetween(last.start, on) + 1;
  final predictedStart = addDays(last.start, averageCycle.round());
  final daysUntilNext = daysBetween(on, predictedStart);
  final window = variability < 1 ? 1 : variability.round();
  final windowStart = addDays(predictedStart, -window);
  final windowEnd = addDays(predictedStart, window);

  final maybeOngoing = last.end == null &&
      dayOfCycle <= (averagePeriod.round() + 2) &&
      dayOfCycle >= 1;
  final inPeriod = isPeriodDay(on, relevant) || maybeOngoing;
  final inWindow = on.compareTo(windowStart) >= 0 && on.compareTo(windowEnd) <= 0;

  String phase;
  if (inPeriod) {
    phase = 'period';
  } else if (inWindow && daysUntilNext < 0) {
    phase = 'expected_period';
  } else if (daysUntilNext >= 0 && daysUntilNext <= 3) {
    phase = 'premenstrual';
  } else {
    phase = 'regular';
  }

  final confidence = lengths.length < 2
      ? 'low'
      : (lengths.length < 4 || variability > 4 ? 'medium' : 'high');

  final basisDe = lengths.length < 2
      ? 'Aus der vorhandenen Aufzeichnung lassen sich noch keine eigenen '
          'Zykluslängen berechnen; daher wird ein Richtwert von 28 Tagen verwendet.'
      : 'Aus ${lengths.length} aufgezeichneten Zyklen ergibt sich eine durchschnittliche '
          'Länge von ${averageCycle.toStringAsFixed(1)} Tagen'
          '${variability > 0 ? ' mit einer Schwankung von etwa ${variability.toStringAsFixed(1)} Tagen' : ''}.';
  final basisEn = lengths.length < 2
      ? 'The recorded history does not yet contain cycle lengths, so a reference '
          'value of 28 days is used.'
      : '${lengths.length} recorded cycles give an average length of '
          '${averageCycle.toStringAsFixed(1)} days'
          '${variability > 0 ? ' with a variation of about ${variability.toStringAsFixed(1)} days' : ''}.';

  final outlookDe = 'Der letzte erfasste Beginn war am ${last.start}. '
      'Danach liegt der geschätzte nächste Beginn bei $predictedStart '
      '(möglicher Zeitraum $windowStart bis $windowEnd). '
      'Am $on ist Tag $dayOfCycle des erfassten Zyklus.';
  final outlookEn = 'The last recorded start was ${last.start}. '
      'The estimated next start is $predictedStart '
      '(possible range $windowStart to $windowEnd). '
      '$on is day $dayOfCycle of the recorded cycle.';
  const disclaimerDe = 'Dies ist eine persönliche Statistik aus deinen eigenen '
      'Einträgen – keine Eisprung-, Verhütungs- oder Diagnoseaussage.';
  const disclaimerEn = 'This is a personal statistic based on your own entries – '
      'not ovulation, contraception or diagnosis information.';

  return CycleAssessment(
    on: on,
    recordedPeriods: relevant.length,
    recordedCycles: lengths.length,
    averageCycleDays: averageCycle,
    averagePeriodDays: averagePeriod,
    variabilityDays: variability,
    lastStart: last.start,
    predictedStart: predictedStart,
    windowStart: windowStart,
    windowEnd: windowEnd,
    dayOfCycle: dayOfCycle,
    daysUntilNext: daysUntilNext,
    phase: phase,
    confidence: confidence,
    explanationDe: '$basisDe $outlookDe $disclaimerDe',
    explanationEn: '$basisEn $outlookEn $disclaimerEn',
  );
}

double _sqrt(double value) {
  if (value <= 0) return 0;
  var x = value;
  for (var i = 0; i < 30; i++) {
    x = (x + value / x) / 2;
  }
  return x;
}
