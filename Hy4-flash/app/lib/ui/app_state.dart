import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../core/cycle.dart';
import '../core/i18n.dart';
import '../core/model.dart';
import '../core/repository.dart';
import '../core/store.dart';

class AppState extends ChangeNotifier {
  late final HealthRepository repo;
  late final String dataDirPath;
  late final String keyFilePath;
  String message = '';
  int navIndex = 0;
  String selectedDay = dateKey(DateTime.now());
  String symptomFilter = '';
  String trendNutrient = 'kcal';
  int trendDays = 7;
  bool showAllNutrients = false;

  L10n get l10n => L10n(repo.settings.locale);

  String t(String key) => l10n.t(key);

  AppSettings get settings => repo.settings;

  Future<void> initialize() async {
    final documents = await getApplicationDocumentsDirectory();
    final support = await getApplicationSupportDirectory();
    dataDirPath = '${documents.path}/morphhealth/data';
    keyFilePath = '${support.path}/morphhealth_data_key.bin';
    final store = DataStore(
      dataDir: Directory(dataDirPath),
      keyFile: File(keyFilePath),
    );
    repo = HealthRepository(store);
    await repo.load();
    if (repo.settings.foodBaseUrl == 'https://world.openfoodfacts.org' &&
        defaultFoodBaseUrl != 'https://world.openfoodfacts.org') {
      await repo.updateSettings(
          repo.settings.copyWith(foodBaseUrl: defaultFoodBaseUrl));
    }
    selectedDay = dateKey(DateTime.now());
    notifyListeners();
  }

  Future<void> reload() async {
    await repo.load();
    notifyListeners();
  }

  void setNav(int index) {
    navIndex = index;
    notifyListeners();
  }

  void selectDay(String day) {
    selectedDay = day;
    notifyListeners();
  }

  void setMessage(String value) {
    message = value;
    notifyListeners();
  }

  void refresh() => notifyListeners();

  Future<void> setLocale(String locale) async {
    await repo.updateSettings(repo.settings.copyWith(locale: locale));
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings value) async {
    await repo.updateSettings(value);
    notifyListeners();
  }

  Future<void> addFood(FoodItem food) async {
    await repo.addFood(food);
    notifyListeners();
  }

  Future<void> updateFood(FoodItem food) async {
    await repo.updateFood(food);
    notifyListeners();
  }

  Future<void> deleteFood(String id) async {
    await repo.deleteFood(id);
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    await repo.toggleFavorite(id);
    notifyListeners();
  }

  Future<void> addConsumption(ConsumptionEntry entry) async {
    await repo.addConsumption(entry);
    selectDay(dayOf(entry.at));
  }

  Future<void> updateConsumption(ConsumptionEntry entry) async {
    await repo.updateConsumption(entry);
    notifyListeners();
  }

  Future<void> deleteConsumption(String id) async {
    await repo.deleteConsumption(id);
    notifyListeners();
  }

  Future<void> addWater(WaterEntry entry) async {
    await repo.addWater(entry);
    notifyListeners();
  }

  Future<void> deleteWater(String id) async {
    await repo.deleteWater(id);
    notifyListeners();
  }

  Future<void> addCaffeine(CaffeineEntry entry) async {
    await repo.addCaffeine(entry);
    notifyListeners();
  }

  Future<void> deleteCaffeine(String id) async {
    await repo.deleteCaffeine(id);
    notifyListeners();
  }

  Future<void> addPeriod(PeriodEntry period) async {
    await repo.addPeriod(period);
    notifyListeners();
  }

  Future<void> updatePeriod(PeriodEntry period) async {
    await repo.updatePeriod(period);
    notifyListeners();
  }

  Future<void> deletePeriod(String id) async {
    await repo.deletePeriod(id);
    notifyListeners();
  }

  Future<void> addWeight(WeightEntry entry) async {
    await repo.addWeight(entry);
    notifyListeners();
  }

  Future<void> updateWeight(WeightEntry entry) async {
    await repo.updateWeight(entry);
    notifyListeners();
  }

  Future<void> deleteWeight(String id) async {
    await repo.deleteWeight(id);
    notifyListeners();
  }

  Future<void> addSymptom(SymptomEntry entry) async {
    await repo.addSymptom(entry);
    notifyListeners();
  }

  Future<void> updateSymptom(SymptomEntry entry) async {
    await repo.updateSymptom(entry);
    notifyListeners();
  }

  Future<void> deleteSymptom(String id) async {
    await repo.deleteSymptom(id);
    notifyListeners();
  }

  Future<void> importDocument(Map<String, Object?> document) async {
    await repo.importDocument(document);
    await reload();
  }

  Future<void> wipe() async {
    await repo.wipe();
    await reload();
  }

  CycleAssessment forecast(String on) => assessCycle(repo.data.periods, on);
}
