import 'dart:math';

import '../models/local_date.dart';
import '../models/period_record.dart';
import '../storage/health_repository.dart';

enum CycleForecastStatus {
  insufficientData('insufficient_data'),
  baselineOnly('baseline_only'),
  ongoingPeriod('ongoing_period'),
  upcoming('upcoming'),
  dueSoon('due_soon'),
  overdue('overdue');

  const CycleForecastStatus(this.jsonValue);
  final String jsonValue;
}

enum ForecastConfidence {
  none('none'),
  veryLow('very_low'),
  low('low'),
  medium('medium'),
  high('high');

  const ForecastConfidence(this.jsonValue);
  final String jsonValue;
}

class CycleHistoryRow {
  const CycleHistoryRow({
    required this.record,
    required this.periodDurationDays,
    required this.cycleLengthDays,
    required this.isExcludedGapOrOutlier,
  });

  final PeriodRecord record;
  final int? periodDurationDays;

  /// Interval in days from this period's start to the next period's start.
  final int? cycleLengthDays;
  final bool isExcludedGapOrOutlier;
}

/// Transparent personal cycle planning estimate derived from recorded history (P04, P10).
/// Strictly for personal documentation and planning — no diagnosis, ovulation,
/// fertility, or contraception claims.
class CycleForecast {
  const CycleForecast({
    required this.asOfDate,
    required this.status,
    required this.confidence,
    required this.usedPersonalHistory,
    required this.journalOnlyMode,
    required this.isOngoingPeriod,
    this.currentPeriodStart,
    this.currentCycleDay,
    this.lastPeriodStart,
    this.lastPeriodEnd,
    this.predictedNextStart,
    this.predictedWindowStart,
    this.predictedWindowEnd,
    this.predictedNextEnd,
    this.daysUntilPredictedStart,
    this.estimatedCycleLengthDays,
    this.estimatedPeriodDurationDays,
    this.variabilityDays,
    this.minCycleLengthDays,
    this.maxCycleLengthDays,
    required this.recordedPeriodsCount,
    required this.analyzedCyclesCount,
    required this.excludedOutlierCyclesCount,
    required this.analyzedCycleLengths,
    required this.excludedCycleLengths,
    required this.explanationDe,
    required this.explanationEn,
    required this.disclaimerDe,
    required this.disclaimerEn,
  });

  final LocalDate asOfDate;
  final CycleForecastStatus status;
  final ForecastConfidence confidence;
  final bool usedPersonalHistory;
  final bool journalOnlyMode;
  final bool isOngoingPeriod;
  final LocalDate? currentPeriodStart;
  final int? currentCycleDay;
  final LocalDate? lastPeriodStart;
  final LocalDate? lastPeriodEnd;
  final LocalDate? predictedNextStart;
  final LocalDate? predictedWindowStart;
  final LocalDate? predictedWindowEnd;
  final LocalDate? predictedNextEnd;
  final int? daysUntilPredictedStart;
  final double? estimatedCycleLengthDays;
  final double? estimatedPeriodDurationDays;
  final double? variabilityDays;
  final int? minCycleLengthDays;
  final int? maxCycleLengthDays;
  final int recordedPeriodsCount;
  final int analyzedCyclesCount;
  final int excludedOutlierCyclesCount;
  final List<int> analyzedCycleLengths;
  final List<int> excludedCycleLengths;
  final String explanationDe;
  final String explanationEn;
  final String disclaimerDe;
  final String disclaimerEn;

  String explanationForLocale(String lang) =>
      lang == 'en' ? explanationEn : explanationDe;

  String disclaimerForLocale(String lang) =>
      lang == 'en' ? disclaimerEn : disclaimerDe;

  Map<String, dynamic> toJson() => {
        'as_of': asOfDate.toIsoString(),
        'status': status.jsonValue,
        'confidence': confidence.jsonValue,
        'used_personal_history': usedPersonalHistory,
        'journal_only_mode': journalOnlyMode,
        'is_ongoing_period': isOngoingPeriod,
        'current_period_start': currentPeriodStart?.toIsoString(),
        'current_cycle_day': currentCycleDay,
        'last_period_start': lastPeriodStart?.toIsoString(),
        'last_period_end': lastPeriodEnd?.toIsoString(),
        'predicted_next_start': predictedNextStart?.toIsoString(),
        'predicted_window_start': predictedWindowStart?.toIsoString(),
        'predicted_window_end': predictedWindowEnd?.toIsoString(),
        'predicted_next_end': predictedNextEnd?.toIsoString(),
        'days_until_predicted_start': daysUntilPredictedStart,
        'estimated_cycle_length_days': estimatedCycleLengthDays,
        'estimated_period_duration_days': estimatedPeriodDurationDays,
        'variability_days': variabilityDays,
        'min_cycle_length_days': minCycleLengthDays,
        'max_cycle_length_days': maxCycleLengthDays,
        'recorded_periods_count': recordedPeriodsCount,
        'analyzed_cycles_count': analyzedCyclesCount,
        'excluded_outlier_cycles_count': excludedOutlierCyclesCount,
        'analyzed_cycle_lengths': analyzedCycleLengths,
        'excluded_cycle_lengths': excludedCycleLengths,
        'explanation': {
          'de': explanationDe,
          'en': explanationEn,
        },
        'disclaimer': {
          'de': disclaimerDe,
          'en': disclaimerEn,
        },
      };
}

/// Intelligent personal cycle analysis and planning engine (P04, P10).
///
/// Key properties:
/// 1. Strict temporal causality: `forecast(on)` uses only period records
///    starting on or before `on` (no future lookahead).
/// 2. Gap & outlier resilience: intervals `< 15` days or `> 60` days (likely
///    missed logs or duplicate short bleeds) and extreme deviations (`> 1.75x`
///    median when >= 3 intervals exist) are excluded from the core average and
///    explicitly disclosed in the explanation.
/// 3. Recency adaptation: exponentially weights more recent valid cycles
///    (`decay = 0.78`) while dampening mild outliers via MAD (median absolute
///    deviation), so gradual personal shifts adapt naturally without overreacting
///    to a single unusual month.
/// 4. Honest uncertainty window & confidence rating reflecting sample count
///    and personal variability.
class CycleService {
  const CycleService(this.repository);

  final HealthRepository repository;

  static const int minPhysiologicalCycleDays = 15;
  static const int maxPhysiologicalCycleDays = 60;
  static const double baselineCycleDays = 28.0;
  static const double defaultPeriodDurationDays = 5.0;
  static const double recencyDecay = 0.78;

  static const String _disclaimerDe =
      'Hinweis: Diese Einschätzung dient ausschließlich der persönlichen Dokumentation und Planung. '
      'Sie ersetzt keine medizinische Beratung und eignet sich weder zur Eisprungberechnung noch zur Verhütung oder Diagnose.';
  static const String _disclaimerEn =
      'Note: This estimate is solely for personal documentation and planning. '
      'It is not medical advice and is not intended for ovulation tracking, contraception, or diagnosis.';

  CycleForecast forecast({required LocalDate on}) {
    final journalOnly = repository.preferences.cycleJournalOnly;

    // Causal filter: only consider periods known up to `on`.
    final visiblePeriods = repository.allPeriods
        .where((p) => p.startDate.isOnOrBefore(on))
        .map((p) {
      if (p.endDate != null && p.endDate!.isAfter(on)) {
        // Clamp end date if evaluating a historical date `on` mid-period.
        return p.copyWith(clearEndDate: true);
      }
      return p;
    }).toList()
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    if (visiblePeriods.isEmpty) {
      return CycleForecast(
        asOfDate: on,
        status: CycleForecastStatus.insufficientData,
        confidence: ForecastConfidence.none,
        usedPersonalHistory: false,
        journalOnlyMode: journalOnly,
        isOngoingPeriod: false,
        recordedPeriodsCount: 0,
        analyzedCyclesCount: 0,
        excludedOutlierCyclesCount: 0,
        analyzedCycleLengths: const [],
        excludedCycleLengths: const [],
        explanationDe:
            'Es wurden bis zum ${_fmtDe(on)} noch keine Perioden aufgezeichnet. '
            'Sobald du mindestens eine Periode einträgst, startet die persönliche Übersicht; ab zwei Perioden passt sich die Planung an deine eigene Zykluslänge an.',
        explanationEn:
            'No periods have been recorded up to ${on.toIsoString()}. '
            'Record at least one period to start your personal overview; once two or more periods are recorded, estimates adapt to your own cycle length.',
        disclaimerDe: _disclaimerDe,
        disclaimerEn: _disclaimerEn,
      );
    }

    final latest = visiblePeriods.last;
    final currentCycleDay = on.differenceInDays(latest.startDate) + 1;

    // Determine whether a period is ongoing on `on`:
    // - Explicit endDate covers `on`, OR
    // - No endDate AND we are within a reasonable ongoing span (<= 14 days from start).
    final bool isOngoing;
    if (latest.endDate != null) {
      isOngoing =
          on.isOnOrAfter(latest.startDate) && on.isOnOrBefore(latest.endDate!);
    } else {
      isOngoing = currentCycleDay >= 1 && currentCycleDay <= 14;
    }

    // Collect raw inter-start cycle lengths and completed period durations.
    final rawCycleLengths = <int>[];
    for (var i = 1; i < visiblePeriods.length; i++) {
      final delta =
          visiblePeriods[i].startDate.differenceInDays(visiblePeriods[i - 1].startDate);
      if (delta > 0) {
        rawCycleLengths.add(delta);
      }
    }

    final completedDurations = <int>[];
    for (final p in visiblePeriods) {
      final dur = p.durationDays;
      if (dur != null && dur >= 1 && dur <= 14) {
        completedDurations.add(dur);
      }
    }

    // Filter extreme gaps / unlogged cycles and short duplicate episodes.
    final classified = _filterCycles(rawCycleLengths);
    final analyzed = classified.analyzed;
    final excluded = classified.excluded;

    final estimatedDuration = completedDurations.isEmpty
        ? defaultPeriodDurationDays
        : _round1(_recencyWeightedEstimate(completedDurations));

    if (analyzed.isEmpty) {
      // Only 1 period recorded (or all intervals were unlogged gaps >60d / <15d).
      // Provide transparent provisional baseline orientation clearly marked as non-personal.
      final estCycle = baselineCycleDays;
      final predictedStart = latest.startDate.addDays(estCycle.round());
      final windowRadius = 5;
      final windowStart = predictedStart.subtractDays(windowRadius);
      final windowEnd = predictedStart.addDays(windowRadius);
      final predictedEnd =
          predictedStart.addDays(max(1, estimatedDuration.round()) - 1);
      final daysUntil = predictedStart.differenceInDays(on);

      final status = isOngoing
          ? CycleForecastStatus.ongoingPeriod
          : (daysUntil < 0
              ? CycleForecastStatus.overdue
              : CycleForecastStatus.baselineOnly);

      final excludedNoteDe = excluded.isEmpty
          ? ''
          : ' (${excluded.length} sehr lange oder sehr kurze Abstände wurden als mögliche Dokumentationslücken nicht eingerechnet.)';
      final excludedNoteEn = excluded.isEmpty
          ? ''
          : ' (${excluded.length} very long or very short intervals were excluded as likely logging gaps.)';

      return CycleForecast(
        asOfDate: on,
        status: status,
        confidence: ForecastConfidence.veryLow,
        usedPersonalHistory: false,
        journalOnlyMode: journalOnly,
        isOngoingPeriod: isOngoing,
        currentPeriodStart: isOngoing ? latest.startDate : null,
        currentCycleDay: currentCycleDay,
        lastPeriodStart: latest.startDate,
        lastPeriodEnd: latest.endDate,
        predictedNextStart: predictedStart,
        predictedWindowStart: windowStart,
        predictedWindowEnd: windowEnd,
        predictedNextEnd: predictedEnd,
        daysUntilPredictedStart: daysUntil,
        estimatedCycleLengthDays: estCycle,
        estimatedPeriodDurationDays: estimatedDuration,
        variabilityDays: null,
        minCycleLengthDays: null,
        maxCycleLengthDays: null,
        recordedPeriodsCount: visiblePeriods.length,
        analyzedCyclesCount: 0,
        excludedOutlierCyclesCount: excluded.length,
        analyzedCycleLengths: const [],
        excludedCycleLengths: excluded,
        explanationDe:
            'Bisher liegt noch kein vollständiger auswertbarer Zyklusabstand aus deiner persönlichen Historie vor$excludedNoteDe. '
            'Bis eine weitere Periode aufgezeichnet ist, zeigt MorphHealth lediglich eine unverbindliche grobe Orientierung von 28 Tagen (±$windowRadius Tage) ab dem ${_fmtDe(latest.startDate)} an. '
            'Sobald du mindestens zwei aufeinanderfolgende Perioden erfasst hast, basiert die Einschätzung auf deinem eigenen Verlauf.',
        explanationEn:
            'There is not yet a complete analyzable cycle interval from your personal history$excludedNoteEn. '
            'Until another period is recorded, MorphHealth shows only a tentative 28-day baseline orientation (±$windowRadius days) from ${latest.startDate.toIsoString()}. '
            'Once two or more consecutive periods are recorded, estimates adapt to your own pattern.',
        disclaimerDe: _disclaimerDe,
        disclaimerEn: _disclaimerEn,
      );
    }

    // Personal history calculation using recency-weighted robust estimation.
    final estCycle = _round1(_recencyWeightedRobustEstimate(analyzed));
    final variability = _round1(_weightedStdDev(analyzed, estCycle));
    final minLen = analyzed.reduce(min);
    final maxLen = analyzed.reduce(max);

    final ForecastConfidence confidence;
    final int windowRadius;
    if (analyzed.length == 1) {
      confidence = ForecastConfidence.low;
      windowRadius = 4;
    } else if (analyzed.length <= 3) {
      confidence =
          variability <= 4.0 ? ForecastConfidence.medium : ForecastConfidence.low;
      windowRadius = max(2, min(7, (variability * 1.25).ceil() + 1));
    } else {
      if (variability <= 3.2) {
        confidence = ForecastConfidence.high;
        windowRadius = max(2, min(5, (variability * 1.15).ceil()));
      } else if (variability <= 6.5) {
        confidence = ForecastConfidence.medium;
        windowRadius = max(3, min(8, (variability * 1.25).ceil()));
      } else {
        confidence = ForecastConfidence.low;
        windowRadius = max(4, min(10, (variability * 1.35).ceil()));
      }
    }

    final predictedStart = latest.startDate.addDays(estCycle.round());
    final windowStart = predictedStart.subtractDays(windowRadius);
    final windowEnd = predictedStart.addDays(windowRadius);
    final predictedEnd =
        predictedStart.addDays(max(1, estimatedDuration.round()) - 1);
    final daysUntil = predictedStart.differenceInDays(on);

    final CycleForecastStatus status;
    if (isOngoing) {
      status = CycleForecastStatus.ongoingPeriod;
    } else if (daysUntil < 0) {
      status = CycleForecastStatus.overdue;
    } else if (daysUntil <= windowRadius) {
      status = CycleForecastStatus.dueSoon;
    } else {
      status = CycleForecastStatus.upcoming;
    }

    final explDe = _buildExplanationDe(
      on: on,
      latestStart: latest.startDate,
      currentCycleDay: currentCycleDay,
      isOngoing: isOngoing,
      analyzed: analyzed,
      excluded: excluded,
      estCycle: estCycle,
      estDuration: estimatedDuration,
      variability: variability,
      minLen: minLen,
      maxLen: maxLen,
      predictedStart: predictedStart,
      windowStart: windowStart,
      windowEnd: windowEnd,
      daysUntil: daysUntil,
      confidence: confidence,
    );

    final explEn = _buildExplanationEn(
      on: on,
      latestStart: latest.startDate,
      currentCycleDay: currentCycleDay,
      isOngoing: isOngoing,
      analyzed: analyzed,
      excluded: excluded,
      estCycle: estCycle,
      estDuration: estimatedDuration,
      variability: variability,
      minLen: minLen,
      maxLen: maxLen,
      predictedStart: predictedStart,
      windowStart: windowStart,
      windowEnd: windowEnd,
      daysUntil: daysUntil,
      confidence: confidence,
    );

    return CycleForecast(
      asOfDate: on,
      status: status,
      confidence: confidence,
      usedPersonalHistory: true,
      journalOnlyMode: journalOnly,
      isOngoingPeriod: isOngoing,
      currentPeriodStart: isOngoing ? latest.startDate : null,
      currentCycleDay: currentCycleDay,
      lastPeriodStart: latest.startDate,
      lastPeriodEnd: latest.endDate,
      predictedNextStart: predictedStart,
      predictedWindowStart: windowStart,
      predictedWindowEnd: windowEnd,
      predictedNextEnd: predictedEnd,
      daysUntilPredictedStart: daysUntil,
      estimatedCycleLengthDays: estCycle,
      estimatedPeriodDurationDays: estimatedDuration,
      variabilityDays: variability,
      minCycleLengthDays: minLen,
      maxCycleLengthDays: maxLen,
      recordedPeriodsCount: visiblePeriods.length,
      analyzedCyclesCount: analyzed.length,
      excludedOutlierCyclesCount: excluded.length,
      analyzedCycleLengths: analyzed,
      excludedCycleLengths: excluded,
      explanationDe: explDe,
      explanationEn: explEn,
      disclaimerDe: _disclaimerDe,
      disclaimerEn: _disclaimerEn,
    );
  }

  /// Returns chronological cycle history rows (newest first for display)
  /// including calculated cycle lengths and whether an interval was excluded
  /// as an unlogged gap/outlier.
  List<CycleHistoryRow> buildHistory() {
    final periods = repository.allPeriods;
    if (periods.isEmpty) return const [];

    final rawLengths = <int>[];
    for (var i = 1; i < periods.length; i++) {
      rawLengths.add(periods[i].startDate.differenceInDays(periods[i - 1].startDate));
    }
    final filtered = _filterCycles(rawLengths);
    final excludedFlags = filtered.excludedIndices;

    final rows = <CycleHistoryRow>[];
    for (var i = 0; i < periods.length; i++) {
      final hasNext = i + 1 < periods.length;
      final cycleLen = hasNext ? rawLengths[i] : null;
      final isExcluded = hasNext && excludedFlags.contains(i);
      rows.add(
        CycleHistoryRow(
          record: periods[i],
          periodDurationDays: periods[i].durationDays,
          cycleLengthDays: cycleLen,
          isExcludedGapOrOutlier: isExcluded,
        ),
      );
    }
    return rows.reversed.toList();
  }

  /// Checks whether [date] falls within any recorded period span.
  PeriodRecord? periodCoveringDate(
    LocalDate date, {
    LocalDate? referenceToday,
  }) {
    for (final p in repository.allPeriods) {
      if (p.containsDate(date, referenceToday: referenceToday)) {
        return p;
      }
    }
    return null;
  }

  /// Validates that a new or updated period record has valid ordering and does
  /// not overlap an existing distinct period record.
  String? validatePeriodSpan({
    required LocalDate startDate,
    LocalDate? endDate,
    String? editingId,
    String languageCode = 'de',
  }) {
    if (endDate != null && endDate.isBefore(startDate)) {
      return languageCode == 'en'
          ? 'End date cannot be earlier than start date.'
          : 'Das Enddatum darf nicht vor dem Beginndatum liegen.';
    }
    final effectiveEnd = endDate ?? startDate;
    for (final existing in repository.allPeriods) {
      if (existing.id == editingId) continue;
      final existingEnd = existing.endDate ?? existing.startDate;
      final overlaps = !effectiveEnd.isBefore(existing.startDate) &&
          !startDate.isAfter(existingEnd);
      if (overlaps) {
        return languageCode == 'en'
            ? 'This period overlaps an existing entry (${existing.startDate.toIsoString()}).'
            : 'Dieser Zeitraum überschneidet sich mit einem vorhandenen Eintrag (${_fmtDe(existing.startDate)}).';
      }
    }
    return null;
  }

  // --- Statistical Helpers ---

  ({List<int> analyzed, List<int> excluded, Set<int> excludedIndices})
      _filterCycles(List<int> rawLengths) {
    final physiological = <int>[];
    final excludedIndices = <int>{};

    for (var i = 0; i < rawLengths.length; i++) {
      final len = rawLengths[i];
      if (len < minPhysiologicalCycleDays || len > maxPhysiologicalCycleDays) {
        excludedIndices.add(i);
      } else {
        physiological.add(len);
      }
    }

    // If we have >= 3 physiological intervals, also detect likely missed-cycle
    // gaps (e.g. a 56-day interval in a regular 28-day history -> ~2x median).
    if (physiological.length >= 3) {
      final med = _median(physiological);
      for (var i = 0; i < rawLengths.length; i++) {
        if (excludedIndices.contains(i)) continue;
        final len = rawLengths[i];
        if (len > med * 1.72 && (len - med) >= 16) {
          excludedIndices.add(i);
        }
      }
    }

    final analyzed = <int>[];
    final excluded = <int>[];
    for (var i = 0; i < rawLengths.length; i++) {
      if (excludedIndices.contains(i)) {
        excluded.add(rawLengths[i]);
      } else {
        analyzed.add(rawLengths[i]);
      }
    }
    return (
      analyzed: analyzed,
      excluded: excluded,
      excludedIndices: excludedIndices,
    );
  }

  double _median(List<int> values) {
    final sorted = List<int>.from(values)..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid].toDouble();
    return (sorted[mid - 1] + sorted[mid]) / 2.0;
  }

  double _recencyWeightedEstimate(List<int> values) {
    var weightedSum = 0.0;
    var weightTotal = 0.0;
    final n = values.length;
    for (var i = 0; i < n; i++) {
      final age = (n - 1) - i;
      final w = pow(recencyDecay, age).toDouble();
      weightedSum += values[i] * w;
      weightTotal += w;
    }
    return weightedSum / weightTotal;
  }

  /// Combines exponential recency weighting with MAD-based Huber dampening so
  /// recent gradual shifts are tracked accurately while a single unusual cycle
  /// does not skew the next estimate excessively.
  double _recencyWeightedRobustEstimate(List<int> values) {
    if (values.length <= 2) {
      return _recencyWeightedEstimate(values);
    }
    final med = _median(values);
    final absDevs = values.map((v) => (v - med).abs()).toList()..sort();
    final mid = absDevs.length ~/ 2;
    final mad = absDevs.length.isOdd
        ? absDevs[mid]
        : (absDevs[mid - 1] + absDevs[mid]) / 2.0;
    final robustScale = max(2.0, mad * 1.4826);

    var weightedSum = 0.0;
    var weightTotal = 0.0;
    final n = values.length;
    for (var i = 0; i < n; i++) {
      final age = (n - 1) - i;
      final recencyW = pow(recencyDecay, age).toDouble();
      final z = (values[i] - med).abs() / robustScale;
      // Huber weight: full weight within 1.8 robust SD, smoothly down-weighted beyond.
      final robustW = z <= 1.8 ? 1.0 : (1.8 / z);
      final w = recencyW * robustW;
      weightedSum += values[i] * w;
      weightTotal += w;
    }
    return weightedSum / weightTotal;
  }

  double _weightedStdDev(List<int> values, double center) {
    if (values.length <= 1) return 0.0;
    var sumSq = 0.0;
    var weightTotal = 0.0;
    final n = values.length;
    for (var i = 0; i < n; i++) {
      final age = (n - 1) - i;
      final w = pow(recencyDecay, age).toDouble();
      final diff = values[i] - center;
      sumSq += w * diff * diff;
      weightTotal += w;
    }
    return sqrt(sumSq / weightTotal);
  }

  static double _round1(double v) => (v * 10).roundToDouble() / 10;

  static String _fmtDe(LocalDate d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  String _buildExplanationDe({
    required LocalDate on,
    required LocalDate latestStart,
    required int currentCycleDay,
    required bool isOngoing,
    required List<int> analyzed,
    required List<int> excluded,
    required double estCycle,
    required double estDuration,
    required double variability,
    required int minLen,
    required int maxLen,
    required LocalDate predictedStart,
    required LocalDate windowStart,
    required LocalDate windowEnd,
    required int daysUntil,
    required ForecastConfidence confidence,
  }) {
    final buf = StringBuffer();
    final cycleStr = estCycle.toStringAsFixed(1).replaceAll('.', ',');
    final durStr = estDuration.toStringAsFixed(1).replaceAll('.', ',');
    final varStr = variability.toStringAsFixed(1).replaceAll('.', ',');

    buf.write(
      'Auswertung von ${analyzed.length} ${analyzed.length == 1 ? 'aufgezeichnetem Zyklus' : 'aufgezeichneten Zyklen'} '
      '(aktuell Zyklustag $currentCycleDay seit dem ${_fmtDe(latestStart)}): '
      'Deine gewichtete persönliche Zykluslänge liegt bei $cycleStr Tagen '
      '(Spanne $minLen–$maxLen Tage, Schwankung ±$varStr Tage), '
      'die typische Blutungsdauer bei $durStr Tagen. '
      'Jüngere Zyklen fließen dabei stärker in die Schätzung ein.',
    );

    if (excluded.isNotEmpty) {
      buf.write(
        ' ${excluded.length} stark abweichende ${excluded.length == 1 ? 'Abstand' : 'Abstände'} '
        '(${excluded.join(', ')} Tage) wurden als wahrscheinliche Dokumentationslücken oder Ausreißer herausgerechnet.',
      );
    }

    if (isOngoing) {
      buf.write(
        ' Deine aktuelle Periode läuft seit dem ${_fmtDe(latestStart)}. '
        'Das voraussichtliche Planungsfenster für die nächste Periode liegt zwischen ${_fmtDe(windowStart)} und ${_fmtDe(windowEnd)} (Schwerpunkt ${_fmtDe(predictedStart)}).',
      );
    } else if (daysUntil < 0) {
      final over = -daysUntil;
      buf.write(
        ' Der geschätzte Beginn (${_fmtDe(predictedStart)}) liegt $over ${over == 1 ? 'Tag' : 'Tage'} zurück; '
        'persönliche Schwankungen sind üblich (Planungsfenster ${_fmtDe(windowStart)}–${_fmtDe(windowEnd)}).',
      );
    } else if (daysUntil == 0) {
      buf.write(
        ' Der geschätzte Beginn fällt auf heute (${_fmtDe(predictedStart)}), '
        'mit einem persönlichen Planungsfenster vom ${_fmtDe(windowStart)} bis ${_fmtDe(windowEnd)}.',
      );
    } else {
      buf.write(
        ' Voraussichtlicher Beginn in $daysUntil ${daysUntil == 1 ? 'Tag' : 'Tagen'} um den ${_fmtDe(predictedStart)} '
        '(Planungsfenster ${_fmtDe(windowStart)} bis ${_fmtDe(windowEnd)}).',
      );
    }

    final confText = switch (confidence) {
      ForecastConfidence.high =>
        ' Die Zuverlässigkeit ist hoch (regelmäßiger Verlauf und mehrere Zyklen vorhanden).',
      ForecastConfidence.medium =>
        ' Die Zuverlässigkeit ist mittel (mäßige Schwankung oder erst wenige Zyklen vorhanden).',
      ForecastConfidence.low =>
        ' Die Zuverlässigkeit ist noch gering (erst ein Zyklus oder deutlich schwankende Abstände).',
      _ => '',
    };
    buf.write(confText);
    return buf.toString();
  }

  String _buildExplanationEn({
    required LocalDate on,
    required LocalDate latestStart,
    required int currentCycleDay,
    required bool isOngoing,
    required List<int> analyzed,
    required List<int> excluded,
    required double estCycle,
    required double estDuration,
    required double variability,
    required int minLen,
    required int maxLen,
    required LocalDate predictedStart,
    required LocalDate windowStart,
    required LocalDate windowEnd,
    required int daysUntil,
    required ForecastConfidence confidence,
  }) {
    final buf = StringBuffer();
    final cycleStr = estCycle.toStringAsFixed(1);
    final durStr = estDuration.toStringAsFixed(1);
    final varStr = variability.toStringAsFixed(1);

    buf.write(
      'Based on ${analyzed.length} recorded ${analyzed.length == 1 ? 'cycle' : 'cycles'} '
      '(currently cycle day $currentCycleDay since ${latestStart.toIsoString()}): '
      'your recency-weighted personal cycle length is $cycleStr days '
      '(range $minLen–$maxLen days, variability ±$varStr days), '
      'with an estimated period duration of $durStr days. '
      'More recent cycles carry higher weight.',
    );

    if (excluded.isNotEmpty) {
      buf.write(
        ' ${excluded.length} unusual ${excluded.length == 1 ? 'interval' : 'intervals'} '
        '(${excluded.join(', ')} days) were excluded as likely logging gaps or outliers.',
      );
    }

    if (isOngoing) {
      buf.write(
        ' Your current period started on ${latestStart.toIsoString()}. '
        'The expected planning window for the next period is ${windowStart.toIsoString()} to ${windowEnd.toIsoString()} (center ${predictedStart.toIsoString()}).',
      );
    } else if (daysUntil < 0) {
      final over = -daysUntil;
      buf.write(
        ' The estimated start (${predictedStart.toIsoString()}) was $over ${over == 1 ? 'day' : 'days'} ago; '
        'natural personal variation is normal (window ${windowStart.toIsoString()}–${windowEnd.toIsoString()}).',
      );
    } else if (daysUntil == 0) {
      buf.write(
        ' The estimated start falls on today (${predictedStart.toIsoString()}), '
        'with a planning window from ${windowStart.toIsoString()} to ${windowEnd.toIsoString()}.',
      );
    } else {
      buf.write(
        ' Estimated start in $daysUntil ${daysUntil == 1 ? 'day' : 'days'} around ${predictedStart.toIsoString()} '
        '(planning window ${windowStart.toIsoString()} to ${windowEnd.toIsoString()}).',
      );
    }

    final confText = switch (confidence) {
      ForecastConfidence.high =>
        ' Confidence is high due to consistent intervals across multiple cycles.',
      ForecastConfidence.medium =>
        ' Confidence is medium due to moderate variability or a modest number of cycles.',
      ForecastConfidence.low =>
        ' Confidence is low because only one cycle is available or intervals vary widely.',
      _ => '',
    };
    buf.write(confText);
    return buf.toString();
  }
}
