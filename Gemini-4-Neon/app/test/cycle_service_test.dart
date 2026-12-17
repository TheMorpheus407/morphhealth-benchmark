import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/models/local_date.dart';
import 'package:morphhealth/core/models/period_record.dart';
import 'package:morphhealth/core/services/cycle_service.dart';
import 'package:morphhealth/core/storage/health_repository.dart';

void main() {
  group('Intelligent personal CycleService', () {
    late Directory tmp;
    late HealthRepository repo;
    late CycleService service;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('mh_cycle_test_');
      repo = await HealthRepository.open(
        dataDir: tmp.path,
        masterKey: VaultCrypto.randomBytes(32),
        clock: OffsetAwareFixedClock.parse('2026-09-23T10:00:00Z'),
      );
      service = CycleService(repo);
    });

    tearDown(() async {
      if (await tmp.exists()) await tmp.delete(recursive: true);
    });

    test('handles empty history honestly without fabricating dates', () {
      final f = service.forecast(on: LocalDate(2026, 9, 23));
      expect(f.status, CycleForecastStatus.insufficientData);
      expect(f.confidence, ForecastConfidence.none);
      expect(f.predictedNextStart, isNull);
      expect(f.usedPersonalHistory, isFalse);
      expect(f.disclaimerDe, contains('keine medizinische'));
      expect(f.disclaimerEn.toLowerCase(), contains('not medical advice'));
    });

    test('adapts to personal 31-day cycle rather than static 28-day calendar', () async {
      // 5 consecutive 31-day cycles
      var start = LocalDate(2026, 4, 1);
      for (var i = 0; i < 6; i++) {
        await repo.upsertPeriod(
          PeriodRecord(
            id: 'p_$i',
            startDate: start,
            endDate: start.addDays(4),
          ),
        );
        start = start.addDays(31);
      }

      // Last period started 2026-09-03 (April 1 + 5*31 = 155 days -> Sept 3)
      final lastStart = LocalDate(2026, 4, 1).addDays(155);
      final f = service.forecast(on: lastStart.addDays(15));
      expect(f.usedPersonalHistory, isTrue);
      expect(f.confidence, ForecastConfidence.high);
      expect(f.estimatedCycleLengthDays, closeTo(31.0, 0.1));
      expect(f.predictedNextStart, lastStart.addDays(31));
      expect(f.analyzedCyclesCount, 5);
      expect(f.explanationDe, contains('31,0'));
      expect(f.explanationEn, contains('31.0'));
    });

    test('excludes unlogged gap (e.g. 60+ days) and discloses exclusion transparently', () async {
      // 29d, 28d, 59d (missed one cycle!), 29d, 28d
      final starts = [
        LocalDate(2026, 2, 1),
        LocalDate(2026, 3, 2), // +29
        LocalDate(2026, 3, 30), // +28
        LocalDate(2026, 5, 28), // +59 (missed log gap!)
        LocalDate(2026, 6, 26), // +29
        LocalDate(2026, 7, 24), // +28
      ];
      for (var i = 0; i < starts.length; i++) {
        await repo.upsertPeriod(
          PeriodRecord(
            id: 'p_$i',
            startDate: starts[i],
            endDate: starts[i].addDays(4),
          ),
        );
      }

      final f = service.forecast(on: LocalDate(2026, 8, 5));
      expect(f.excludedOutlierCyclesCount, 1);
      expect(f.excludedCycleLengths, [59]);
      expect(f.analyzedCyclesCount, 4);
      expect(f.estimatedCycleLengthDays, inInclusiveRange(28.0, 29.0));
      expect(f.explanationDe, contains('59'));
      expect(f.explanationEn, contains('59'));
    });

    test('enforces strict temporal causality with no future lookahead', () async {
      await repo.upsertPeriod(
        PeriodRecord(
          id: 'p1',
          startDate: LocalDate(2026, 6, 1),
          endDate: LocalDate(2026, 6, 5),
        ),
      );
      await repo.upsertPeriod(
        PeriodRecord(
          id: 'p2',
          startDate: LocalDate(2026, 7, 1), // +30
          endDate: LocalDate(2026, 7, 5),
        ),
      );
      await repo.upsertPeriod(
        PeriodRecord(
          id: 'p3',
          startDate: LocalDate(2026, 8, 10), // +40 (future relative to July 15!)
          endDate: LocalDate(2026, 8, 14),
        ),
      );

      final midJuly = service.forecast(on: LocalDate(2026, 7, 15));
      expect(midJuly.recordedPeriodsCount, 2);
      expect(midJuly.analyzedCycleLengths, [30]);
      expect(midJuly.predictedNextStart, LocalDate(2026, 7, 31));
    });

    test('spotting day logs do not falsely create periods and overlap validation works', () async {
      await repo.upsertPeriod(
        PeriodRecord(
          id: 'p1',
          startDate: LocalDate(2026, 9, 1),
          endDate: LocalDate(2026, 9, 5),
        ),
      );
      await repo.upsertPeriodDayLog(
        PeriodDayLog(date: LocalDate(2026, 9, 15), flow: FlowIntensity.spotting),
      );
      final f = service.forecast(on: LocalDate(2026, 9, 16));
      expect(f.recordedPeriodsCount, 1);
      expect(f.lastPeriodStart, LocalDate(2026, 9, 1));

      final overlapErr = service.validatePeriodSpan(
        startDate: LocalDate(2026, 9, 4),
        endDate: LocalDate(2026, 9, 8),
      );
      expect(overlapErr, isNotNull);
    });
  });
}
