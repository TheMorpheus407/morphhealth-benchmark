import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/clock/clock.dart';
import '../core/config/food_api_config.dart';
import '../core/crypto/vault_crypto.dart';
import '../core/models/food_item.dart';
import '../core/models/history_item.dart';
import '../core/models/hydration_entry.dart';
import '../core/models/id_generator.dart';
import '../core/models/local_date.dart';
import '../core/models/meal_entry.dart';
import '../core/models/nutrition_goals.dart';
import '../core/models/period_record.dart';
import '../core/models/symptom_entry.dart';
import '../core/models/user_preferences.dart';
import '../core/models/weight_entry.dart';
import '../core/services/backup_service.dart';
import '../core/services/cycle_service.dart';
import '../core/services/food_api_client.dart';
import '../core/services/history_service.dart';
import '../core/services/nutrition_service.dart';
import '../core/storage/health_repository.dart';
import '../platform/android_bridge.dart';

/// Central application controller connecting Flutter UI to the exact same
/// core repository and domain services used by `./mh`.
class AppController extends ChangeNotifier {
  AppController({
    required this.repository,
    required this.clock,
    required this.platformBridge,
    required FoodHttpTransport httpTransport,
    FoodApiConfig? defaultFoodConfig,
  })  : _httpTransport = httpTransport,
        _defaultFoodConfig =
            defaultFoodConfig ?? FoodApiConfig.fromEnvironment(),
        nutritionService = NutritionService(repository),
        cycleService = CycleService(repository),
        backupService = BackupService(repository),
        selectedDate = clock.today() {
    historyService = HistoryService(repository, nutritionService, cycleService);
  }

  final HealthRepository repository;
  final AppClock clock;
  final AndroidPlatformBridge platformBridge;
  final FoodHttpTransport _httpTransport;
  final FoodApiConfig _defaultFoodConfig;

  final NutritionService nutritionService;
  final CycleService cycleService;
  final BackupService backupService;
  late final HistoryService historyService;

  LocalDate selectedDate;
  bool _busy = false;

  bool get isBusy => _busy;

  UserPreferences get preferences => repository.preferences;
  NutritionGoals get nutritionGoals => repository.nutritionGoals;
  LocalDate get today => clock.today();

  Locale get locale => Locale(preferences.languageCode);

  ThemeMode get themeMode => switch (preferences.themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  FoodApiConfig get effectiveFoodApiConfig {
    final override = preferences.foodApiBaseUrlOverride;
    if (override != null && override.trim().isNotEmpty) {
      try {
        return _defaultFoodConfig.copyWith(baseUrl: override);
      } catch (_) {
        return _defaultFoodConfig;
      }
    }
    return _defaultFoodConfig;
  }

  FoodApiConfig get defaultFoodApiConfig => _defaultFoodConfig;

  OpenFoodFactsClient get foodApiClient => OpenFoodFactsClient(
        config: effectiveFoodApiConfig,
        transport: _httpTransport,
      );

  static Future<AppController> bootstrap({
    AndroidPlatformBridge? bridge,
    AppClock? clock,
  }) async {
    final platform = bridge ?? AndroidPlatformBridge();
    final appClock = clock ?? SystemClock();
    String dataDir;
    Uint8List masterKey;

    if (Platform.isAndroid) {
      final info = await platform.getVaultInfo();
      dataDir = info.dataDir;
      masterKey = info.masterKey;
    } else {
      // Fallback for widget tests or local desktop execution.
      final dir = await Directory.systemTemp.createTemp('morphhealth_vault_');
      dataDir = dir.path;
      masterKey = VaultCrypto.randomBytes(32);
    }

    final repo = await HealthRepository.open(
      dataDir: dataDir,
      masterKey: masterKey,
      clock: appClock,
    );

    return AppController(
      repository: repo,
      clock: appClock,
      platformBridge: platform,
      httpTransport: PlatformFoodHttpTransport(platform),
    );
  }

  void selectDate(LocalDate date) {
    if (selectedDate == date) return;
    selectedDate = date;
    notifyListeners();
  }

  // --- Preferences & Goals ---

  Future<void> updatePreferences(UserPreferences prefs) async {
    await repository.setPreferences(prefs);
    notifyListeners();
  }

  Future<void> setLanguage(String languageCode) =>
      updatePreferences(preferences.copyWith(languageCode: languageCode));

  Future<void> setThemeMode(String mode) =>
      updatePreferences(preferences.copyWith(themeMode: mode));

  Future<void> toggleModule(HealthModule module, bool visible) async {
    final next = Set<HealthModule>.from(preferences.visibleModules);
    if (visible) {
      next.add(module);
    } else {
      next.remove(module);
    }
    await updatePreferences(preferences.copyWith(visibleModules: next));
  }

  Future<void> setWeightUnit(WeightUnit unit) =>
      updatePreferences(preferences.copyWith(weightUnit: unit));

  Future<void> setCycleJournalOnly(bool enabled) =>
      updatePreferences(preferences.copyWith(cycleJournalOnly: enabled));

  Future<void> setOnlineFoodSearchEnabled(bool enabled) =>
      updatePreferences(preferences.copyWith(onlineFoodSearchEnabled: enabled));

  Future<void> setFoodApiBaseUrlOverride(String? url) async {
    if (url == null || url.trim().isEmpty) {
      await updatePreferences(
        preferences.copyWith(clearFoodApiBaseUrlOverride: true),
      );
      return;
    }
    final normalized = FoodApiConfig.normalizeOrigin(url);
    await updatePreferences(
      preferences.copyWith(foodApiBaseUrlOverride: normalized),
    );
  }

  Future<void> updateNutritionGoals(NutritionGoals goals) async {
    await repository.setNutritionGoals(goals);
    notifyListeners();
  }

  // --- Foods & Nutrition ---

  Future<void> saveFood(FoodItem food) async {
    await repository.upsertFood(food);
    notifyListeners();
  }

  Future<void> deleteFood(String id) async {
    await repository.deleteFood(id);
    notifyListeners();
  }

  Future<void> toggleFavoriteFood(FoodItem food) async {
    final existing = repository.getFoodById(food.id);
    final nowIso = clock.nowIsoString();
    final updated = (existing ?? food).copyWith(
      isFavorite: !(existing?.isFavorite ?? food.isFavorite),
      createdAt: (existing?.createdAt.isNotEmpty ?? false)
          ? existing!.createdAt
          : nowIso,
      updatedAt: nowIso,
    );
    await repository.upsertFood(updated);
    notifyListeners();
  }

  Future<void> saveMeal(MealEntry entry) async {
    await repository.upsertMeal(entry);
    notifyListeners();
  }

  Future<void> deleteMeal(String id) async {
    await repository.deleteMeal(id);
    notifyListeners();
  }

  Future<void> relogMeal(
    MealEntry source, {
    LocalDate? targetDate,
    MealType? mealType,
  }) async {
    final date = targetDate ?? selectedDate;
    final entry = nutritionService.buildRelogEntry(
      source,
      targetDate: date,
      timestamp: _timestampForDate(date),
      mealType: mealType,
    );
    await repository.upsertMeal(entry);
    notifyListeners();
  }

  Future<void> addWater(int amountMl, {LocalDate? date, String? note}) async {
    final d = date ?? selectedDate;
    final entry = WaterEntry(
      id: IdGenerator.nextId('water'),
      amountMl: amountMl,
      localDate: d,
      timestamp: _timestampForDate(d),
      note: note,
    );
    await repository.upsertWater(entry);
    notifyListeners();
  }

  Future<void> saveWater(WaterEntry entry) async {
    await repository.upsertWater(entry);
    notifyListeners();
  }

  Future<void> deleteWater(String id) async {
    await repository.deleteWater(id);
    notifyListeners();
  }

  Future<void> addCaffeine(
    double amountMg, {
    LocalDate? date,
    String? label,
    String? note,
  }) async {
    final d = date ?? selectedDate;
    final entry = CaffeineEntry(
      id: IdGenerator.nextId('caff'),
      amountMg: amountMg,
      localDate: d,
      timestamp: _timestampForDate(d),
      label: label,
      note: note,
    );
    await repository.upsertCaffeine(entry);
    notifyListeners();
  }

  Future<void> saveCaffeine(CaffeineEntry entry) async {
    await repository.upsertCaffeine(entry);
    notifyListeners();
  }

  Future<void> deleteCaffeine(String id) async {
    await repository.deleteCaffeine(id);
    notifyListeners();
  }

  // --- Cycle ---

  Future<void> savePeriod(PeriodRecord record) async {
    await repository.upsertPeriod(record);
    notifyListeners();
  }

  Future<void> deletePeriod(String id) async {
    await repository.deletePeriod(id);
    notifyListeners();
  }

  Future<void> savePeriodDayLog(PeriodDayLog log) async {
    await repository.upsertPeriodDayLog(log);
    notifyListeners();
  }

  // --- Weight ---

  Future<void> saveWeight(WeightEntry entry) async {
    await repository.upsertWeight(entry);
    notifyListeners();
  }

  Future<void> deleteWeight(String id) async {
    await repository.deleteWeight(id);
    notifyListeners();
  }

  // --- Symptoms ---

  Future<void> saveSymptom(SymptomEntry entry) async {
    await repository.upsertSymptom(entry);
    notifyListeners();
  }

  Future<void> deleteSymptom(String id) async {
    await repository.deleteSymptom(id);
    notifyListeners();
  }

  // --- Search & Day Detail ---

  DayDetailSnapshot dayDetail(LocalDate date) =>
      historyService.dayDetail(date, referenceToday: today);

  List<HistoryItem> searchHistory(HistoryFilter filter) => historyService.search(
        filter,
        languageCode: preferences.languageCode,
        weightUnit: preferences.weightUnit,
      );

  // --- Export / Import / Encrypted Backup / Secure Wipe ---

  Future<SavedDocumentResult?> exportPortableJsonToDevice() async {
    return _runBusy(() async {
      final jsonStr = backupService.exportPortableJsonString(pretty: true);
      final bytes = Uint8List.fromList(utf8.encode(jsonStr));
      final stamp = today.toIsoString();
      return platformBridge.createDocument(
        suggestedName: 'morphhealth-export-$stamp.json',
        mimeType: 'application/json',
        bytes: bytes,
      );
    });
  }

  Future<ImportReport?> importPortableJsonFromDevice() async {
    return _runBusy(() async {
      final doc = await platformBridge.openDocument();
      if (doc == null) return null;
      final jsonStr = utf8.decode(doc.bytes);
      final report = await backupService.importPortableJsonString(jsonStr);
      notifyListeners();
      return report;
    });
  }

  Future<SavedDocumentResult?> exportEncryptedBackupToDevice(
    String passphrase,
  ) async {
    return _runBusy(() async {
      final portableJson = backupService.exportPortableJsonString(pretty: false);
      // Run Argon2id + AES-256-GCM off the UI thread so animations never hitch.
      final bytes = await compute(
        _encryptBackupInIsolate,
        (portableJson, passphrase),
      );
      final stamp = today.toIsoString();
      return platformBridge.createDocument(
        suggestedName: 'morphhealth-backup-$stamp.mhbackup',
        mimeType: 'application/octet-stream',
        bytes: bytes,
      );
    });
  }

  Future<ImportReport?> restoreEncryptedBackupFromDevice(
    String passphrase,
  ) async {
    return _runBusy(() async {
      final doc = await platformBridge.openDocument();
      if (doc == null) return null;
      final jsonStr = await compute(
        _decryptBackupInIsolate,
        (doc.bytes, passphrase),
      );
      final report = await backupService.importPortableJsonString(jsonStr);
      notifyListeners();
      return report;
    });
  }

  Future<void> wipeAllLocalData() async {
    await _runBusy(() async {
      Uint8List newKey;
      if (Platform.isAndroid) {
        newKey = await platformBridge.rotateMasterKey();
      } else {
        newKey = VaultCrypto.randomBytes(32);
      }
      await repository.wipeAll(newMasterKey: newKey);
      selectedDate = clock.today();
      notifyListeners();
    });
  }

  String _timestampForDate(LocalDate d) {
    final now = clock.now();
    if (d == today) {
      return now.toUtc().toIso8601String();
    }
    return DateTime(d.year, d.month, d.day, now.hour, now.minute)
        .toUtc()
        .toIso8601String();
  }

  Future<T> _runBusy<T>(Future<T> Function() action) async {
    _busy = true;
    notifyListeners();
    try {
      return await action();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}

Future<Uint8List> _encryptBackupInIsolate((String, String) args) {
  return VaultCrypto.encryptBackup(
    portableJson: args.$1,
    passphrase: args.$2,
  );
}

Future<String> _decryptBackupInIsolate((Uint8List, String) args) {
  return VaultCrypto.decryptBackup(
    backupBytes: args.$1,
    passphrase: args.$2,
  );
}
