import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/config/food_api_config.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/maintenance/jsonl_protocol.dart';
import 'package:morphhealth/core/models/food_item.dart';
import 'package:morphhealth/core/models/health_document.dart';
import 'package:morphhealth/core/models/history_item.dart';
import 'package:morphhealth/core/models/hydration_entry.dart';
import 'package:morphhealth/core/models/local_date.dart';
import 'package:morphhealth/core/models/meal_entry.dart';
import 'package:morphhealth/core/models/nutrients.dart';
import 'package:morphhealth/core/models/nutrition_goals.dart';
import 'package:morphhealth/core/models/period_record.dart';
import 'package:morphhealth/core/models/symptom_entry.dart';
import 'package:morphhealth/core/models/user_preferences.dart';
import 'package:morphhealth/core/models/weight_entry.dart';
import 'package:morphhealth/core/services/backup_service.dart';
import 'package:morphhealth/core/services/cycle_service.dart';
import 'package:morphhealth/core/services/food_api_client.dart';
import 'package:morphhealth/core/services/history_service.dart';
import 'package:morphhealth/core/services/nutrition_service.dart';
import 'package:morphhealth/core/storage/health_repository.dart';

void main() {
  group('10,000+ entries performance & P10 JSONL protocol', () {
    test('handles 10,500 multi-year encrypted diary entries swiftly across search, day detail, and reopen', () async {
      final tmp = await Directory.systemTemp.createTemp('mh_scale_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final key = VaultCrypto.randomBytes(32);
      final anchor = LocalDate(2026, 9, 23);
      final clock = OffsetAwareFixedClock.parse('2026-09-23T12:00:00Z');

      final food = FoodItem(
        id: 'f1',
        name: 'Vollkornbrot mit Saaten',
        source: FoodSource.custom,
        baseUnit: BaseUnit.g,
        servingSize: 45,
        servingUnit: BaseUnit.g,
        nutrientsPer100: NutrientProfile({
          NutrientKey.caloriesKcal: 250,
          NutrientKey.proteinG: 9.0,
          NutrientKey.carbsG: 42.0,
          NutrientKey.fatG: 4.5,
          NutrientKey.ironMg: 2.4,
        }),
        createdAt: '2023-01-01T08:00:00Z',
        updatedAt: '2023-01-01T08:00:00Z',
      );

      final meals = <MealEntry>[];
      final waters = <WaterEntry>[];
      final caffeines = <CaffeineEntry>[];
      final weights = <WeightEntry>[];
      final symptoms = <SymptomEntry>[];
      final periods = <PeriodRecord>[];

      // 4 years (~1,460 days): 4 meals + 2 waters + 1 caffeine + periodic weights/symptoms/periods = 10,500+ entries
      for (var dayIdx = 0; dayIdx < 1300; dayIdx++) {
        final d = anchor.subtractDays(dayIdx);
        final iso = d.toIsoString();
        for (var m = 0; m < 4; m++) {
          meals.add(
            MealEntry.fromFood(
              id: 'm_${dayIdx}_$m',
              food: food,
              amount: 80 + m * 10,
              unit: AmountUnit.g,
              mealType: MealType.values[m],
              localDate: d,
              timestamp: '${iso}T${(8 + m * 3).toString().padLeft(2, '0')}:00:00Z',
              note: dayIdx == 500 && m == 1 ? 'SpezialTrefferNadel' : null,
            ),
          );
        }
        waters.add(
          WaterEntry(
            id: 'w_${dayIdx}_0',
            amountMl: 500,
            localDate: d,
            timestamp: '${iso}T10:00:00Z',
          ),
        );
        waters.add(
          WaterEntry(
            id: 'w_${dayIdx}_1',
            amountMl: 750,
            localDate: d,
            timestamp: '${iso}T15:00:00Z',
          ),
        );
        caffeines.add(
          CaffeineEntry(
            id: 'c_$dayIdx',
            amountMg: 80,
            localDate: d,
            timestamp: '${iso}T08:30:00Z',
            label: 'Kaffee',
          ),
        );
        if (dayIdx % 2 == 0) {
          weights.add(
            WeightEntry(
              id: 'wt_$dayIdx',
              date: d,
              weightKg: 68.0 + (dayIdx % 7) * 0.1,
            ),
          );
        }
        if (dayIdx % 2 == 0) {
          symptoms.add(
            SymptomEntry(
              id: 'sy_$dayIdx',
              name: dayIdx % 4 == 0 ? 'Kopfschmerzen' : 'Müdigkeit',
              intensity: dayIdx % 11,
              localDate: d,
              timestamp: '${iso}T18:00:00Z',
            ),
          );
        }
        if (dayIdx % 29 == 0) {
          periods.add(
            PeriodRecord(
              id: 'per_$dayIdx',
              startDate: d,
              endDate: d.addDays(4),
            ),
          );
        }
      }

      final doc = HealthDocument(
        exportedAt: clock.nowIsoString(),
        preferences: UserPreferences.defaults(),
        nutritionGoals: const NutritionGoals(caloriesKcal: 2000, waterMl: 2000),
        foods: [food],
        mealEntries: meals,
        waterEntries: waters,
        caffeineEntries: caffeines,
        periodRecords: periods,
        periodDayLogs: const [],
        weightEntries: weights,
        symptomEntries: symptoms,
      );
      expect(doc.totalEntryCount, greaterThanOrEqualTo(10000));

      final repo = await HealthRepository.open(
        dataDir: tmp.path,
        masterKey: key,
        clock: clock,
      );

      final swSave = Stopwatch()..start();
      await repo.replaceWithDocument(doc);
      swSave.stop();

      final swOpen = Stopwatch()..start();
      final reopened = await HealthRepository.open(
        dataDir: tmp.path,
        masterKey: key,
        clock: clock,
      );
      swOpen.stop();

      expect(reopened.totalDiaryEntryCount, doc.totalEntryCount);

      final nutSvc = NutritionService(reopened);
      final cycSvc = CycleService(reopened);
      final histSvc = HistoryService(reopened, nutSvc, cycSvc);

      // Needle-in-a-haystack free-text search across >10,000 entries
      final swSearch = Stopwatch()..start();
      final needle = histSvc.search(
        const HistoryFilter(query: 'SpezialTrefferNadel'),
      );
      swSearch.stop();
      expect(needle.length, 1);
      expect(needle.first.id, 'm_500_1');

      // Date-range + module filter across >10,000 entries
      final swRange = Stopwatch()..start();
      final ranged = histSvc.search(
        HistoryFilter(
          fromDate: anchor.subtractDays(27),
          toDate: anchor,
          modules: const {HealthModule.weight, HealthModule.symptoms},
        ),
      );
      swRange.stop();
      expect(ranged.length, 28);

      // 28-day nutrition trend
      final swTrend = Stopwatch()..start();
      final trend28 = nutSvc.buildTrend(
        endDate: anchor,
        days: 28,
        nutrient: NutrientKey.ironMg,
      );
      swTrend.stop();
      expect(trend28.points.length, 28);

      // Generous upper bounds verifying responsive real-world performance even in JIT tests
      expect(swSave.elapsedMilliseconds, lessThan(4000));
      expect(swOpen.elapsedMilliseconds, lessThan(4000));
      expect(swSearch.elapsedMilliseconds, lessThan(500));
      expect(swRange.elapsedMilliseconds, lessThan(500));
      expect(swTrend.elapsedMilliseconds, lessThan(200));
    });

    test('MaintenanceProtocol enforces guards and round-trips describe -> import -> export -> queries', () async {
      final tmp = await Directory.systemTemp.createTemp('mh_proto_test_');
      addTearDown(() => tmp.delete(recursive: true));

      final clock = OffsetAwareFixedClock.parse('2026-09-23T09:00:00+02:00');
      final repo = await HealthRepository.open(
        dataDir: tmp.path,
        masterKey: VaultCrypto.randomBytes(32),
        clock: clock,
      );

      final protocol = MaintenanceProtocol(
        repository: repo,
        nutritionService: NutritionService(repo),
        cycleService: CycleService(repo),
        backupService: BackupService(repo),
        foodApiClient: OpenFoodFactsClient(
          config: const FoodApiConfig(
            baseUrl: 'https://example.invalid',
            userAgent: 'Test/1.0',
          ),
        ),
        clock: clock,
      );

      final desc = await protocol.handleRequest({'request_id': 1, 'op': 'describe'});
      expect(desc['ok'], isTrue);
      expect(desc['request_id'], 1);
      final sample = desc['data']['sample_document'] as Map<String, dynamic>;

      final noConfirm = await protocol.handleRequest({
        'request_id': 2,
        'op': 'portable.import',
        'document': sample,
      });
      expect(noConfirm['ok'], isFalse);

      final imp = await protocol.handleRequest({
        'request_id': 3,
        'op': 'portable.import',
        'document': sample,
        'confirm_replace': true,
      });
      expect(imp['ok'], isTrue);

      final day = await protocol.handleRequest({
        'request_id': 4,
        'op': 'nutrition.day',
        'date': '2026-09-23',
      });
      expect(day['ok'], isTrue);
      expect((day['data']['nutrients'] as Map).length, 31);

      final fc = await protocol.handleRequest({
        'request_id': 5,
        'op': 'cycle.forecast',
        'on': '2026-09-23',
      });
      expect(fc['ok'], isTrue);
      expect(fc['data']['used_personal_history'], isTrue);

      final exp = await protocol.handleRequest({
        'request_id': 6,
        'op': 'portable.export',
        'ack_plaintext': true,
      });
      expect(exp['ok'], isTrue);
      expect(exp['data']['format'], HealthDocument.formatId);
    });
  });
}
