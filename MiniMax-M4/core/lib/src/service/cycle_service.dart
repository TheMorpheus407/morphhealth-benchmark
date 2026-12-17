/// Periodentracker: Aufzeichnungen, Blutungsstärke und persönliche Einschätzung.
///
/// Die Einschätzung wertet ausschließlich die eigene Historie aus. Sie ist
/// keine Diagnose, keine Eisprungberechnung und keine Verhütungsmethode.
library;

import 'dart:math' as math;

import '../model/cycle.dart';
import '../model/record.dart';
import '../storage/journal_store.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/ids.dart';
import 'settings_service.dart';

/// Status der persönlichen Einschätzung.
enum ForecastStatus {
  /// Keine Periode aufgezeichnet.
  noData('no_data'),

  /// Zu wenige Daten für eine Einschätzung (weniger als zwei Beginne).
  insufficientData('insufficient_data'),

  /// Erwarteter Beginn liegt in der Zukunft oder im aktuellen Zeitfenster.
  ok('ok'),

  /// Das Zeitfenster ist verstrichen, ohne dass eine Periode erfasst wurde.
  overdue('overdue');

  const ForecastStatus(this.key);

  final String key;
}

/// Regelmäßigkeit der aufgezeichneten Zyklen.
enum Regularity {
  unknown('unknown'),
  regular('regular'),
  somewhatVariable('somewhat_variable'),
  irregular('irregular');

  const Regularity(this.key);

  final String key;
}

/// Belastbarkeit der Einschätzung.
enum Confidence {
  none('none'),
  low('low'),
  medium('medium'),
  high('high');

  const Confidence(this.key);

  final String key;
}

/// Ergebnis der Auswertung für einen Betrachtungstag.
class CycleForecast {
  const CycleForecast({
    required this.on,
    required this.enabled,
    required this.status,
    required this.regularity,
    required this.confidence,
    required this.periodsRecorded,
    required this.cyclesAnalyzed,
    required this.cyclesExcluded,
    required this.periodsAnalyzedForLength,
    this.medianCycleLength,
    this.meanCycleLength,
    this.minCycleLength,
    this.maxCycleLength,
    this.sdCycleLength,
    this.medianPeriodLength,
    this.lastPeriodStart,
    this.lastPeriodEnd,
    this.lastPeriodOpen = false,
    this.expectedStart,
    this.windowStart,
    this.windowEnd,
    this.daysUntilExpected,
    this.cycleDay,
    this.bleedingOnDate = false,
    this.nextExpectedStart,
  });

  final LocalDate on;

  /// Ob die App die Einschätzung anzeigt (Einstellung).
  final bool enabled;

  final ForecastStatus status;
  final Regularity regularity;
  final Confidence confidence;

  final int periodsRecorded;
  final int cyclesAnalyzed;
  final int cyclesExcluded;
  final int periodsAnalyzedForLength;

  final double? medianCycleLength;
  final double? meanCycleLength;
  final int? minCycleLength;
  final int? maxCycleLength;
  final double? sdCycleLength;
  final double? medianPeriodLength;

  final LocalDate? lastPeriodStart;
  final LocalDate? lastPeriodEnd;
  final bool lastPeriodOpen;

  /// Erwarteter Beginn der nächsten Periode.
  final LocalDate? expectedStart;

  /// Zeitfenster um [expectedStart].
  final LocalDate? windowStart;
  final LocalDate? windowEnd;

  /// Tage bis zum erwarteten Beginn (negativ = überfällig).
  final int? daysUntilExpected;

  /// Zyklustag (1 = erster Tag der letzten Periode) oder `null`.
  final int? cycleDay;

  final bool bleedingOnDate;

  /// Erwarteter Beginn des übernächsten Zyklus, wenn der aktuelle überfällig ist.
  final LocalDate? nextExpectedStart;

  bool get hasEstimate => expectedStart != null;

  /// Erklärungstext in der gewünschten Sprache.
  String explanation(String locale) =>
      locale == 'en' ? _explanationEn() : _explanationDe();

  String _explanationDe() {
    final buffer = StringBuffer();
    switch (status) {
      case ForecastStatus.noData:
        buffer.write(
          'Es ist noch keine Periode aufgezeichnet. Erfassen Sie mindestens '
          'zwei Periodenbeginne, damit MorphHealth eine persönliche '
          'Einschätzung berechnen kann.',
        );
      case ForecastStatus.insufficientData:
        buffer.write(
          'Es liegt erst ein Periodenbeginn vor. Für eine Einschätzung werden '
          'mindestens zwei aufgezeichnete Beginne benötigt, weil sich die '
          'Zykluslänge nur aus dem Abstand zweier Beginne ergibt.',
        );
      case ForecastStatus.ok:
      case ForecastStatus.overdue:
        buffer.write(
          'Grundlage sind $cyclesAnalyzed aufgezeichnete Zyklen mit einer '
          'mittleren Länge von ${_number(medianCycleLength!, 'de')} Tagen '
          '(kürzester ${minCycleLength!} Tage, längster ${maxCycleLength!} '
          'Tage, Standardabweichung ${_number(sdCycleLength!, 'de')} Tage). '
          'Daraus ergibt sich als erwarteter Beginn der '
          '${_date(expectedStart!, 'de')}',
        );
        if (windowStart != null && windowEnd != null) {
          buffer.write(
            ' mit einem Zeitfenster vom ${_date(windowStart!, 'de')} bis '
            'zum ${_date(windowEnd!, 'de')}.',
          );
        } else {
          buffer.write('.');
        }
        if (cyclesExcluded > 0) {
          buffer.write(
            ' $cyclesExcluded Abstände außerhalb von '
            '$minPlausibleCycleLength bis $maxPlausibleCycleLength Tagen '
            'wurden nicht berücksichtigt.',
          );
        }
        if (status == ForecastStatus.overdue) {
          buffer.write(
            ' Dieser Termin liegt ${daysUntilExpected!.abs()} Tage vor dem '
            'Betrachtungstag, ohne dass eine Periode erfasst wurde. Der '
            'nächste Zyklus würde nach ${_number(medianCycleLength!, 'de')} '
            'Tagen am ${_date(nextExpectedStart!, 'de')} erwartet.',
          );
        }
        buffer.write(
          ' Die Einschätzung beruht ausschließlich auf Ihren Aufzeichnungen; '
          'sie ist keine Diagnose, keine Eisprungberechnung und keine '
          'Verhütungsmethode.',
        );
    }
    if (!enabled) {
      buffer.write(
        ' In den Einstellungen ist die Einschätzung deaktiviert; die App '
        'zeigt derzeit nur Ihre Aufzeichnungen.',
      );
    }
    return buffer.toString();
  }

  String _explanationEn() {
    final buffer = StringBuffer();
    switch (status) {
      case ForecastStatus.noData:
        buffer.write(
          'No period has been recorded yet. Record at least two period starts '
          'so that MorphHealth can compute a personal estimate.',
        );
      case ForecastStatus.insufficientData:
        buffer.write(
          'Only one period start has been recorded. At least two starts are '
          'needed for an estimate, because the cycle length can only be '
          'derived from the gap between two starts.',
        );
      case ForecastStatus.ok:
      case ForecastStatus.overdue:
        buffer.write(
          'The estimate is based on $cyclesAnalyzed recorded cycles with a '
          'median length of ${_number(medianCycleLength!, 'en')} days '
          '(shortest ${minCycleLength!} days, longest ${maxCycleLength!} '
          'days, standard deviation ${_number(sdCycleLength!, 'en')} days). '
          'This yields ${_date(expectedStart!, 'en')} as the expected start',
        );
        if (windowStart != null && windowEnd != null) {
          buffer.write(
            ' with a window from ${_date(windowStart!, 'en')} to '
            '${_date(windowEnd!, 'en')}.',
          );
        } else {
          buffer.write('.');
        }
        if (cyclesExcluded > 0) {
          buffer.write(
            ' $cyclesExcluded gaps outside '
            '$minPlausibleCycleLength to $maxPlausibleCycleLength days were '
            'not taken into account.',
          );
        }
        if (status == ForecastStatus.overdue) {
          buffer.write(
            ' That date is ${daysUntilExpected!.abs()} days before the '
            'reference day without a recorded period. The following cycle '
            'would be expected on ${_date(nextExpectedStart!, 'en')} after '
            '${_number(medianCycleLength!, 'en')} days.',
          );
        }
        buffer.write(
          ' The estimate relies solely on your own records; it is not a '
          'diagnosis, not an ovulation calculation and not a contraceptive '
          'method.',
        );
    }
    if (!enabled) {
      buffer.write(
        ' The estimate is disabled in the settings; the app currently shows '
        'only your records.',
      );
    }
    return buffer.toString();
  }

  Map<String, Object?> toJson() => <String, Object?>{
        'on': on.toIso(),
        'forecast_enabled': enabled,
        'status': status.key,
        'regularity': regularity.key,
        'confidence': confidence.key,
        'periods_recorded': periodsRecorded,
        'cycles_analyzed': cyclesAnalyzed,
        'cycles_excluded': cyclesExcluded,
        'period_lengths_analyzed': periodsAnalyzedForLength,
        'cycle_length_days': <String, Object?>{
          'median': medianCycleLength,
          'mean': meanCycleLength,
          'min': minCycleLength,
          'max': maxCycleLength,
          'standard_deviation': sdCycleLength,
        },
        'period_length_days': <String, Object?>{
          'median': medianPeriodLength,
        },
        'last_period': <String, Object?>{
          'start': lastPeriodStart?.toIso(),
          'end': lastPeriodEnd?.toIso(),
          'open': lastPeriodOpen,
        },
        'expected_start': expectedStart?.toIso(),
        'window': <String, Object?>{
          'start': windowStart?.toIso(),
          'end': windowEnd?.toIso(),
        },
        'days_until_expected': daysUntilExpected,
        'cycle_day': cycleDay,
        'bleeding_on_date': bleedingOnDate,
        'next_expected_start': nextExpectedStart?.toIso(),
        'explanation': <String, String>{
          'de': explanation('de'),
          'en': explanation('en'),
        },
        'method': <String, Object?>{
          'cycle_length_source': 'start_to_start',
          'statistic': 'median',
          'window_half_width': windowStart == null || expectedStart == null
              ? null
              : expectedStart!.differenceInDays(windowStart!),
          'plausible_range_days': <int>[minPlausibleCycleLength, maxPlausibleCycleLength],
          'max_cycles_used': maxCyclesUsed,
        },
      };

  static String _number(double value, String locale) {
    final rounded = (value * 10).roundToDouble() / 10;
    final text = rounded == rounded.roundToDouble()
        ? rounded.toStringAsFixed(0)
        : rounded.toStringAsFixed(1);
    return locale == 'de' ? text.replaceAll('.', ',') : text;
  }

  static String _date(LocalDate date, String locale) {
    if (locale == 'de') {
      return '${date.day.toString().padLeft(2, '0')}.'
          '${date.month.toString().padLeft(2, '0')}.${date.year}';
    }
    return date.toIso();
  }
}

/// Untergrenze für plausible Zykluslängen in Tagen.
const int minPlausibleCycleLength = 10;

/// Obergrenze für plausible Zykluslängen in Tagen.
const int maxPlausibleCycleLength = 90;

/// Höchstzahl der Zyklen, die in die Statistik eingehen.
const int maxCyclesUsed = 12;

/// Information zu einem Kalendertag für die Monatsansicht.
class CycleDayInfo {
  const CycleDayInfo({
    required this.date,
    required this.inPeriod,
    required this.flow,
    required this.isPredictedWindow,
    required this.isExpectedStart,
    required this.isToday,
    required this.isFuture,
    this.cycleDay,
  });

  final LocalDate date;
  final bool inPeriod;
  final FlowIntensity? flow;
  final bool isPredictedWindow;
  final bool isExpectedStart;
  final bool isToday;
  final bool isFuture;
  final int? cycleDay;
}

class CycleService {
  CycleService({
    required JournalStore store,
    required Clock clock,
    required SettingsService settings,
  })  : _store = store,
        _clock = clock,
        _settings = settings;

  /// Längste Periode, die gespeichert werden kann (Tage).
  static const int maxPeriodLength = 90;

  final JournalStore _store;
  final Clock _clock;
  final SettingsService _settings;

  /// Alle Perioden, aufsteigend nach Beginn.
  List<Period> periods() {
    final result = _store.ofKind<Period>(RecordKind.period);
    result.sort((a, b) => a.startDate.compareTo(b.startDate));
    return result;
  }

  /// Alle Blutungstage, aufsteigend nach Datum.
  List<BleedingDay> bleedingDays() => _store.ofKind<BleedingDay>(RecordKind.bleeding);

  /// Periode, die [date] einschließt, oder `null`.
  Period? periodOn(LocalDate date) {
    for (final period in periods()) {
      if (period.covers(date)) return period;
    }
    return null;
  }

  BleedingDay? bleedingOn(LocalDate date) {
    for (final day in _store.onDate<BleedingDay>(RecordKind.bleeding, date)) {
      return day;
    }
    return null;
  }

  /// Speichert eine Periode. Ist [flow] gesetzt, wird die Blutungsstärke für
  /// alle Tage der Periode übernommen.
  Future<Period> savePeriod({
    String? id,
    required LocalDate startDate,
    LocalDate? endDate,
    bool clearEndDate = false,
    FlowIntensity? flow,
    String? notes,
    bool clearNotes = false,
  }) async {
    final existing = id == null ? null : _store.byId<Period>(id);
    if (id != null && existing == null) {
      throw MorphHealthException(
        ErrorCodes.notFound,
        'Periode $id wurde nicht gefunden.',
      );
    }
    final end = clearEndDate ? null : (endDate ?? existing?.endDate);
    if (end != null && end.isBefore(startDate)) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Das Enddatum darf nicht vor dem Beginndatum liegen.',
      );
    }
    if (end != null && end.differenceInDays(startDate) + 1 > maxPeriodLength) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Eine Periode darf höchstens $maxPeriodLength Tage dauern.',
      );
    }
    _assertNoOverlap(id: existing?.id, start: startDate, end: end);

    final now = _clock.nowUtc();
    final period = Period(
      id: existing?.id ?? newId(),
      startDate: startDate,
      endDate: end,
      notes: clearNotes ? null : _trimOrNull(notes) ?? existing?.notes,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _store.put(period);

    // Blutungstage an die neue Periode anpassen.
    final rangeEnd = end ?? startDate;
    final inRange = <String>{
      for (var i = 0; i <= rangeEnd.differenceInDays(startDate); i++)
        startDate.addDays(i).toIso(),
    };
    for (final day in bleedingDays()) {
      if (day.periodId == period.id && !inRange.contains(day.date.toIso())) {
        await _store.delete(day.id);
      }
    }
    if (flow != null) {
      for (final date in inRange) {
        final parsed = LocalDate.parse(date);
        final current = bleedingOn(parsed);
        await _store.put(BleedingDay(
          id: current?.id ?? newId(),
          date: parsed,
          intensity: flow,
          notes: current?.notes,
          periodId: period.id,
          createdAt: current?.createdAt ?? now,
          updatedAt: now,
        ));
      }
    } else {
      // Vorhandene Blutungstage ohne Periodenzuordnung verknüpfen.
      for (final day in bleedingDays()) {
        if (inRange.contains(day.date.toIso()) && day.periodId == null) {
          await _store.put(day.copyWith(periodId: period.id, updatedAt: now));
        }
      }
    }
    return period;
  }

  /// Löscht eine Periode und die ihr zugeordneten Blutungstage.
  Future<void> deletePeriod(String id) async {
    final period = _store.byId<Period>(id);
    if (period == null) return;
    for (final day in bleedingDays()) {
      if (day.periodId == id) {
        await _store.delete(day.id);
      }
    }
    await _store.delete(id);
  }

  /// Setzt die Blutungsstärke eines Tages (anlegen oder ersetzen).
  Future<BleedingDay> setBleeding({
    required LocalDate date,
    required FlowIntensity intensity,
    String? notes,
    bool clearNotes = false,
  }) async {
    final existing = bleedingOn(date);
    final now = _clock.nowUtc();
    final period = periodOn(date);
    final day = BleedingDay(
      id: existing?.id ?? newId(),
      date: date,
      intensity: intensity,
      notes: clearNotes ? null : (_trimOrNull(notes) ?? existing?.notes),
      periodId: period?.id,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _store.put(day);
    return day;
  }

  /// Entfernt die Blutungsaufzeichnung eines Tages.
  Future<void> clearBleedingOn(LocalDate date) async {
    final existing = bleedingOn(date);
    if (existing != null) {
      await _store.delete(existing.id);
    }
  }

  /// Persönliche Einschätzung für den Betrachtungstag [on].
  CycleForecast forecast({LocalDate? on}) {
    final reference = on ?? LocalDate.fromDateTime(_clock.now());
    final enabled = _settings.settings.cycleForecastEnabled;
    final all = periods();
    final bleeding = bleedingOn(reference) != null;

    if (all.isEmpty) {
      return CycleForecast(
        on: reference,
        enabled: enabled,
        status: ForecastStatus.noData,
        regularity: Regularity.unknown,
        confidence: Confidence.none,
        periodsRecorded: 0,
        cyclesAnalyzed: 0,
        cyclesExcluded: 0,
        periodsAnalyzedForLength: 0,
        bleedingOnDate: bleeding,
      );
    }

    final last = all.last;
    final starts = all.map((period) => period.startDate).toList(growable: false);
    final firstIndex = starts.length > maxCyclesUsed + 1 ? starts.length - maxCyclesUsed - 1 : 0;
    final lengths = <int>[];
    var excluded = 0;
    for (var i = firstIndex + 1; i < starts.length; i++) {
      final length = starts[i].differenceInDays(starts[i - 1]);
      if (length >= minPlausibleCycleLength && length <= maxPlausibleCycleLength) {
        lengths.add(length);
      } else {
        excluded++;
      }
    }

    final periodLengths = <int>[];
    for (final period in all) {
      final length = period.lengthInDays;
      if (length != null && length >= 1 && length <= 30) {
        periodLengths.add(length);
      }
    }
    final usedPeriodLengths = periodLengths.length > maxCyclesUsed
        ? periodLengths.sublist(periodLengths.length - maxCyclesUsed)
        : periodLengths;

    final cycleDay = reference.isOnOrAfter(last.startDate)
        ? reference.differenceInDays(last.startDate) + 1
        : null;

    if (lengths.isEmpty) {
      return CycleForecast(
        on: reference,
        enabled: enabled,
        status: ForecastStatus.insufficientData,
        regularity: Regularity.unknown,
        confidence: Confidence.none,
        periodsRecorded: all.length,
        cyclesAnalyzed: 0,
        cyclesExcluded: excluded,
        periodsAnalyzedForLength: usedPeriodLengths.length,
        medianPeriodLength: usedPeriodLengths.isEmpty
            ? null
            : _median(usedPeriodLengths.map((e) => e.toDouble()).toList()),
        lastPeriodStart: last.startDate,
        lastPeriodEnd: last.endDate,
        lastPeriodOpen: last.isOpen,
        cycleDay: cycleDay,
        bleedingOnDate: bleeding,
      );
    }

    final median = _median(lengths.map((e) => e.toDouble()).toList());
    final mean = lengths.reduce((a, b) => a + b) / lengths.length;
    final variance = lengths
            .map((value) => math.pow(value - mean, 2))
            .reduce((a, b) => a + b) /
        lengths.length;
    final sd = math.sqrt(variance);
    final min = lengths.reduce(math.min);
    final max = lengths.reduce(math.max);

    final regularity = sd <= 2.0
        ? Regularity.regular
        : (sd <= 5.0 ? Regularity.somewhatVariable : Regularity.irregular);

    final Confidence confidence;
    if (lengths.length >= 6 && sd <= 3.0) {
      confidence = Confidence.high;
    } else if (lengths.length >= 3 && sd <= 7.0) {
      confidence = Confidence.medium;
    } else {
      confidence = Confidence.low;
    }

    var spread = math.max(1, sd.ceil());
    if (lengths.length < 3) {
      spread = math.max(spread, 7);
    }
    if (regularity == Regularity.irregular) {
      spread = math.max(spread, ((max - min) / 2).ceil());
    }
    spread = math.min(spread, 21);

    final expected = last.startDate.addDays(median.round());
    final windowStart = expected.addDays(-spread);
    final windowEnd = expected.addDays(spread);
    final daysUntil = expected.differenceInDays(reference);
    final overdue = reference.isAfter(windowEnd);
    final nextExpected = overdue ? expected.addDays(median.round()) : null;

    return CycleForecast(
      on: reference,
      enabled: enabled,
      status: overdue ? ForecastStatus.overdue : ForecastStatus.ok,
      regularity: regularity,
      confidence: confidence,
      periodsRecorded: all.length,
      cyclesAnalyzed: lengths.length,
      cyclesExcluded: excluded,
      periodsAnalyzedForLength: usedPeriodLengths.length,
      medianCycleLength: _round(median),
      meanCycleLength: _round(mean),
      minCycleLength: min,
      maxCycleLength: max,
      sdCycleLength: _round(sd),
      medianPeriodLength: usedPeriodLengths.isEmpty
          ? null
          : _median(usedPeriodLengths.map((e) => e.toDouble()).toList()),
      lastPeriodStart: last.startDate,
      lastPeriodEnd: last.endDate,
      lastPeriodOpen: last.isOpen,
      expectedStart: expected,
      windowStart: windowStart,
      windowEnd: windowEnd,
      daysUntilExpected: daysUntil,
      cycleDay: cycleDay,
      bleedingOnDate: bleeding,
      nextExpectedStart: nextExpected,
    );
  }

  /// Tage eines Monats für die Kalenderansicht.
  List<CycleDayInfo> month(LocalDate month) {
    final first = month.firstOfMonth;
    final days = first.daysInMonth;
    final today = LocalDate.fromDateTime(_clock.now());
    final estimate = forecast(on: today);
    final result = <CycleDayInfo>[];
    for (var i = 0; i < days; i++) {
      final date = first.addDays(i);
      final inPeriod = periodOn(date) != null;
      final flow = bleedingOn(date)?.intensity;
      final inWindow = estimate.enabled &&
          estimate.windowStart != null &&
          estimate.windowEnd != null &&
          date.isBetweenInclusive(estimate.windowStart!, estimate.windowEnd!);
      result.add(CycleDayInfo(
        date: date,
        inPeriod: inPeriod,
        flow: flow,
        isPredictedWindow: inWindow,
        isExpectedStart: estimate.enabled && estimate.expectedStart == date,
        isToday: date == today,
        isFuture: date.isAfter(today),
        cycleDay: estimate.cycleDay != null && estimate.lastPeriodStart != null &&
                date.isOnOrAfter(estimate.lastPeriodStart!)
            ? date.differenceInDays(estimate.lastPeriodStart!) + 1
            : null,
      ));
    }
    return result;
  }

  void _assertNoOverlap({
    String? id,
    required LocalDate start,
    LocalDate? end,
  }) {
    final farFuture = LocalDate(9999, 12, 31);
    final myEnd = end ?? farFuture;
    for (final other in periods()) {
      if (other.id == id) continue;
      final otherEnd = other.endDate ?? farFuture;
      if (!start.isAfter(otherEnd) && !other.startDate.isAfter(myEnd)) {
        throw MorphHealthException(
          ErrorCodes.overlap,
          'Die Periode überschneidet sich mit einer bereits aufgezeichneten '
              'Periode ab dem ${other.startDate.toIso()}.',
          details: <String, Object?>{'other_period_id': other.id},
        );
      }
    }
  }

  static double _median(List<double> values) {
    final sorted = List<double>.of(values)..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return (sorted[middle - 1] + sorted[middle]) / 2;
  }

  static double _round(double value) => (value * 100).roundToDouble() / 100;

  static String? _trimOrNull(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
