import 'dart:convert';
import 'dart:typed_data';

import '../crypto/vault_crypto.dart';
import '../models/food_item.dart';
import '../models/health_document.dart';
import '../models/hydration_entry.dart';
import '../models/local_date.dart';
import '../models/meal_entry.dart';
import '../models/nutrients.dart';
import '../models/nutrition_goals.dart';
import '../models/period_record.dart';
import '../models/symptom_entry.dart';
import '../models/user_preferences.dart';
import '../models/weight_entry.dart';
import '../storage/health_repository.dart';

class ImportReport {
  const ImportReport({
    required this.replaced,
    required this.counts,
    required this.totalEntries,
  });

  final bool replaced;
  final Map<String, int> counts;
  final int totalEntries;

  Map<String, dynamic> toJson() => {
        'replaced': replaced,
        'total_entries': totalEntries,
        'counts': counts,
      };
}

/// Handles machine-readable portable JSON export/import and passphrase-protected
/// `.mhbackup` encrypted backup/restore (P07, P10).
class BackupService {
  const BackupService(this.repository);

  final HealthRepository repository;

  HealthDocument exportDocument() => repository.exportDocument();

  String exportPortableJsonString({bool pretty = true}) {
    final map = repository.exportDocument().toJson();
    if (pretty) {
      return const JsonEncoder.withIndent('  ').convert(map);
    }
    return jsonEncode(map);
  }

  Future<ImportReport> importDocumentMap(Map<String, dynamic> map) async {
    final doc = HealthDocument.fromJson(map);
    await repository.replaceWithDocument(doc);
    return ImportReport(
      replaced: true,
      counts: doc.countsSummary,
      totalEntries: doc.totalEntryCount,
    );
  }

  Future<ImportReport> importPortableJsonString(String jsonStr) async {
    final decoded = jsonDecode(jsonStr);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Portable document root must be a JSON object');
    }
    return importDocumentMap(decoded);
  }

  Future<Uint8List> exportEncryptedBackupBytes({
    required String passphrase,
  }) async {
    final portableJson = exportPortableJsonString(pretty: false);
    return VaultCrypto.encryptBackup(
      portableJson: portableJson,
      passphrase: passphrase,
    );
  }

  Future<ImportReport> restoreEncryptedBackupBytes({
    required Uint8List bytes,
    required String passphrase,
  }) async {
    final jsonStr = await VaultCrypto.decryptBackup(
      backupBytes: bytes,
      passphrase: passphrase,
    );
    return importPortableJsonString(jsonStr);
  }

  /// Builds a complete, valid, directly importable example [HealthDocument]
  /// covering all four areas and all 31 nutrients (used by `./mh describe`).
  static HealthDocument buildSampleDocument(LocalDate anchorDate) {
    final d0 = anchorDate;
    final p4Start = d0.subtractDays(12);
    final p3Start = p4Start.subtractDays(29);
    final p2Start = p3Start.subtractDays(28);
    final p1Start = p2Start.subtractDays(30);

    final oats = FoodItem(
      id: 'food_oats_sample',
      name: 'Haferflocken zart',
      nameDe: 'Haferflocken zart',
      nameEn: 'Rolled Oats',
      brand: 'Beispielmühle',
      barcode: '20003166',
      source: FoodSource.custom,
      baseUnit: BaseUnit.g,
      servingSize: 50,
      servingUnit: BaseUnit.g,
      servingLabel: '1 Portion (50 g)',
      nutrientsPer100: NutrientProfile({
        NutrientKey.caloriesKcal: 372,
        NutrientKey.proteinG: 13.5,
        NutrientKey.carbsG: 58.7,
        NutrientKey.fatG: 7.0,
        NutrientKey.saturatedFatG: 1.3,
        NutrientKey.sugarsG: 0.7,
        NutrientKey.fiberG: 10.0,
        NutrientKey.saltG: 0.02,
        NutrientKey.sodiumMg: 8.0,
        NutrientKey.caffeineMg: 0.0,
        NutrientKey.vitaminAUg: 2.0,
        NutrientKey.vitaminCMg: 0.0,
        NutrientKey.vitaminDUg: 0.0,
        NutrientKey.vitaminEMg: 1.5,
        NutrientKey.vitaminKUg: 2.0,
        NutrientKey.vitaminB1Mg: 0.6,
        NutrientKey.vitaminB2Mg: 0.14,
        NutrientKey.vitaminB3Mg: 1.0,
        NutrientKey.vitaminB5Mg: 1.3,
        NutrientKey.vitaminB6Mg: 0.12,
        NutrientKey.vitaminB7Ug: 20.0,
        NutrientKey.vitaminB9Ug: 56.0,
        NutrientKey.vitaminB12Ug: 0.0,
        NutrientKey.calciumMg: 54.0,
        NutrientKey.ironMg: 4.3,
        NutrientKey.magnesiumMg: 138.0,
        NutrientKey.potassiumMg: 397.0,
        NutrientKey.zincMg: 4.0,
        NutrientKey.seleniumUg: 9.7,
        NutrientKey.iodineUg: 0.5,
        NutrientKey.phosphorusMg: 430.0,
      }),
      isFavorite: true,
      createdAt: '${d0.toIsoString()}T07:00:00Z',
      updatedAt: '${d0.toIsoString()}T07:00:00Z',
    );

    final oatMilk = FoodItem(
      id: 'food_oat_drink_sample',
      name: 'Haferdrink angereichert',
      nameDe: 'Haferdrink angereichert',
      nameEn: 'Fortified Oat Drink',
      source: FoodSource.custom,
      baseUnit: BaseUnit.ml,
      servingSize: 200,
      servingUnit: BaseUnit.ml,
      servingLabel: '1 Glas (200 ml)',
      nutrientsPer100: NutrientProfile({
        NutrientKey.caloriesKcal: 46,
        NutrientKey.proteinG: 0.8,
        NutrientKey.carbsG: 6.6,
        NutrientKey.fatG: 1.5,
        NutrientKey.saturatedFatG: 0.2,
        NutrientKey.sugarsG: 3.3,
        NutrientKey.fiberG: 0.7,
        NutrientKey.saltG: 0.1,
        NutrientKey.sodiumMg: 40.0,
        NutrientKey.vitaminCMg: 12.0,
        NutrientKey.vitaminDUg: 0.75,
        NutrientKey.vitaminB2Mg: 0.21,
        NutrientKey.vitaminB12Ug: 0.38,
        NutrientKey.calciumMg: 120.0,
        NutrientKey.iodineUg: 22.5,
      }),
      isFavorite: false,
      createdAt: '${d0.toIsoString()}T07:00:00Z',
      updatedAt: '${d0.toIsoString()}T07:00:00Z',
    );

    return HealthDocument(
      exportedAt: '${d0.toIsoString()}T08:00:00Z',
      preferences: UserPreferences.defaults(),
      nutritionGoals: const NutritionGoals(
        waterMl: 2000,
        caloriesKcal: 2000,
        proteinG: 80,
        carbsG: 230,
        fatG: 65,
      ),
      foods: [oats, oatMilk],
      mealEntries: [
        MealEntry.fromFood(
          id: 'meal_sample_1',
          food: oats,
          amount: 60,
          unit: AmountUnit.g,
          mealType: MealType.breakfast,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T07:30:00Z',
          note: 'Porridge',
        ),
        MealEntry.fromFood(
          id: 'meal_sample_2',
          food: oatMilk,
          amount: 1,
          unit: AmountUnit.serving,
          mealType: MealType.breakfast,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T07:31:00Z',
        ),
      ],
      waterEntries: [
        WaterEntry(
          id: 'water_sample_1',
          amountMl: 250,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T07:35:00Z',
        ),
        WaterEntry(
          id: 'water_sample_2',
          amountMl: 500,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T12:15:00Z',
        ),
      ],
      caffeineEntries: [
        CaffeineEntry(
          id: 'caff_sample_1',
          amountMg: 80,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T08:00:00Z',
          label: 'Filterkaffee',
        ),
      ],
      periodRecords: [
        PeriodRecord(
          id: 'period_sample_1',
          startDate: p1Start,
          endDate: p1Start.addDays(4),
        ),
        PeriodRecord(
          id: 'period_sample_2',
          startDate: p2Start,
          endDate: p2Start.addDays(4),
        ),
        PeriodRecord(
          id: 'period_sample_3',
          startDate: p3Start,
          endDate: p3Start.addDays(5),
        ),
        PeriodRecord(
          id: 'period_sample_4',
          startDate: p4Start,
          endDate: p4Start.addDays(4),
          note: 'Leichte Müdigkeit am ersten Tag',
        ),
      ],
      periodDayLogs: [
        PeriodDayLog(
          date: p4Start,
          flow: FlowIntensity.medium,
          note: 'Tag 1',
        ),
        PeriodDayLog(
          date: p4Start.addDays(4),
          flow: FlowIntensity.spotting,
        ),
      ],
      weightEntries: [
        WeightEntry(
          id: 'weight_sample_1',
          date: d0.subtractDays(7),
          weightKg: 68.4,
        ),
        WeightEntry(
          id: 'weight_sample_2',
          date: d0,
          weightKg: 68.1,
          note: 'Morgens',
        ),
      ],
      symptomEntries: [
        SymptomEntry(
          id: 'symptom_sample_1',
          name: 'Kopfschmerzen',
          intensity: 3,
          localDate: d0,
          timestamp: '${d0.toIsoString()}T14:20:00Z',
          note: 'Nach langem Bildschirmtag',
        ),
      ],
    );
  }
}
