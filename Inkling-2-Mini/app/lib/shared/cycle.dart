import 'dart:math';

import 'models.dart';

/// Ergebnis der Zyklusschätzung.
class CycleForecast {
  /// 'ok' | 'too-little-data' | 'diary-only' | 'settings-disabled'
  final String status;
  final int? avgCycleLengthDays;
  final int? avgPeriodLengthDays;
  final int sampleCycles;
  final String confidence; // 'low' | 'medium' | 'high' | ''
  final String? nextStart; // YYYY-MM-DD
  final String? nextRangeStart;
  final String? nextRangeEnd;
  final int? daysUntilNext;
  final String explanation; // fertig übersetzter Erklärungstext
  final int cycleCount;

  const CycleForecast({
    required this.status,
    this.avgCycleLengthDays,
    this.avgPeriodLengthDays,
    this.sampleCycles = 0,
    this.confidence = '',
    this.nextStart,
    this.nextRangeStart,
    this.nextRangeEnd,
    this.daysUntilNext,
    this.explanation = '',
    this.cycleCount = 0,
  });

  Map<String, dynamic> toJson() => {
        'status': status,
        'sampleCycles': sampleCycles,
        if (avgCycleLengthDays != null) 'avgCycleLengthDays': avgCycleLengthDays,
        if (avgPeriodLengthDays != null) 'avgPeriodLengthDays': avgPeriodLengthDays,
        if (confidence.isNotEmpty) 'confidence': confidence,
        if (nextStart != null) 'nextStart': nextStart,
        if (nextRangeStart != null) 'nextRangeStart': nextRangeStart,
        if (nextRangeEnd != null) 'nextRangeEnd': nextRangeEnd,
        if (daysUntilNext != null) 'daysUntilNext': daysUntilNext,
        'explanation': explanation,
        'cycleCount': cycleCount,
      };
}

/// Naechster Datum-Wert.
String addDays(String date, int days) {
  final d = DateTime.parse(date).add(Duration(days: days));
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

int daysBetween(String a, String b) =>
    DateTime.parse(b).difference(DateTime.parse(a)).inDays;

/// Berechnet die Zykluseinschätzung aus der aufgezeichneten Historie.
///
/// Naechster Start = letzter Start + gemittelte Zykluslänge. Die
/// Zuverlässigkeit hängt von der Zahl der aufgezeichneten Zyklen und der
/// Variation ab. Fuer weniger als zwei Perioden gibt es keine Vorhersage.
/// Es handelt sich um eine Naeherung ohne medizinische Aussagekraft.
CycleForecast forecastCycle(List<PeriodRecord> records, String today, String locale, bool forecastEnabled) {
  if (!forecastEnabled) {
    return CycleForecast(status: 'settings-disabled', explanation: _explanation(locale, 'settingsDisabled'));
  }

  final sorted = [...records]..sort((a, b) => a.start.compareTo(b.start));
  final starts = sorted.map((r) => r.start).toList();
  final distinctStarts = starts.toSet().toList();

  final intervals = <int>[];
  for (int i = 1; i < distinctStarts.length; i++) {
    final diff = daysBetween(distinctStarts[i - 1], distinctStarts[i]);
    if (diff > 0) intervals.add(diff);
  }

  final completedLengths = <int>[];
  for (final r in sorted) {
    if (r.end != null) {
      final len = daysBetween(r.start, r.end!) + 1;
      if (len > 0) completedLengths.add(len);
    }
  }

  if (distinctStarts.length < 2 || intervals.isEmpty) {
    return CycleForecast(
      status: 'too-little-data',
      cycleCount: distinctStarts.length,
      explanation: _explanation(locale, 'tooLittleData'),
    );
  }

  final avgCycle = (intervals.reduce((a, b) => a + b) / intervals.length);
  final avgPeriod = completedLengths.isEmpty
      ? null
      : (completedLengths.reduce((a, b) => a + b) / completedLengths.length);

  // Standardabweichung der Zykluslängen (Konfidenz).
  double std = 0;
  if (intervals.length >= 2) {
    final variance = intervals.map((i) => (i - avgCycle) * (i - avgCycle)).reduce((a, b) => a + b) / intervals.length;
    std = sqrt(variance);
  }

  String confidence;
  if (intervals.length >= 6 && std <= 3.0) {
    confidence = 'high';
  } else if (intervals.length >= 2 && std <= 5.0) {
    confidence = 'medium';
  } else {
    confidence = 'low';
  }

  final lastStart = distinctStarts.last;
  final avgCycleInt = avgCycle.round();
  final nextStart = addDays(lastStart, avgCycleInt);
  final margin = confidence == 'high' ? 2 : (confidence == 'medium' ? 3 : 4);
  final nextRangeStart = addDays(nextStart, -margin);
  final nextRangeEnd = addDays(nextStart, margin);
  final daysUntil = daysBetween(today, nextStart);

  return CycleForecast(
    status: 'ok',
    avgCycleLengthDays: avgCycleInt,
    avgPeriodLengthDays: avgPeriod?.round(),
    sampleCycles: intervals.length,
    confidence: confidence,
    nextStart: nextStart,
    nextRangeStart: nextRangeStart,
    nextRangeEnd: nextRangeEnd,
    daysUntilNext: daysUntil,
    cycleCount: distinctStarts.length,
    explanation: _explanation(
      locale,
      'ok',
      sampleCycles: intervals.length,
      avgCycle: avgCycleInt,
      avgPeriod: avgPeriod?.round(),
      confidence: confidence,
      daysUntil: daysUntil,
    ),
  );
}

String _explanation(String locale, String key, {int sampleCycles = 0, int avgCycle = 0, int? avgPeriod, String confidence = '', int daysUntil = 0}) {
  final de = locale.startsWith('de');
  switch (key) {
    case 'settings-disabled':
      return de
          ? 'Prognose ist in den Einstellungen deaktiviert (Tagebuch-Modus).'
          : 'Forecast is disabled in settings (diary mode).';
    case 'settingsDisabled':
      return de
          ? 'Prognose ist in den Einstellungen deaktiviert (Tagebuch-Modus).'
          : 'Forecast is disabled in settings (diary mode).';
    case 'tooLittleData':
      return de
          ? 'Noch keine verlässlichen Daten – erfasse mindestens 2 Perioden (Beginn und ggf. Ende), um eine persönliche Einschätzung zu erhalten. Es wird keine Diagnose oder medizinische Empfehlung abgegeben.'
          : 'No reliable data yet – record at least 2 periods (start and optionally end) to get a personal estimate. No diagnosis or medical recommendation is given.';
    case 'ok':
      final conf = de
          ? (confidence == 'high' ? 'hohe Zuverlässigkeit' : confidence == 'medium' ? 'mittlere Zuverlässigkeit' : 'geringe Zuverlässigkeit')
          : (confidence == 'high' ? 'high reliability' : confidence == 'medium' ? 'moderate reliability' : 'low reliability');
      final periodPart = avgPeriod != null
          ? (de ? ' mit einer durchschnittlichen Dauer von ca. $avgPeriod Tagen' : ' with an average length of about $avgPeriod days')
          : '';
      return de
          ? 'Geschätzt aus deiner erfassten Historie ($sampleCycles Zyklen, Ø $avgCycle Tage zwischen Perioden$periodPart). Die Einschätzung hat $conf; die tatsächliche Periode kann abweichen. Es handelt sich um eine einfache Näherung ohne medizinische Aussagekraft.'
          : 'Estimated from your recorded history ($sampleCycles cycles, avg. $avgCycle days between periods$periodPart). The estimate has $conf; the actual period may differ. This is a simple approximation, not a medical prediction.';
    default:
      return '';
  }
}
