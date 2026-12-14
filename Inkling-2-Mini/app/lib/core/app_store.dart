import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:cryptography/helpers.dart';

import '../shared/models.dart';
import '../shared/data_service.dart';
import '../shared/storage.dart';
import '../shared/food_api.dart';
import 'app_config.dart';

/// Gemeinsame Anwendungs-State. Hält den gesamten Datenbestand im Speicher
/// und persistiert den verschlüsselten Datenbestand (AES-256-GCM) nach jeder
/// Änderung.
///
/// Der Schlüssel (32 Byte) liegt ausschließlich in der Keystore-gesicherten
/// App-Speichericherung; er wird nie in einer Datei neben den Daten gespeichert.
class AppStore extends ChangeNotifier {
  static const String keyId = 'morphhealth.local.key.v1';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();
  final AppConfig config;

  /// Override für Tests: direktes Datenverzeichnis (überspringt path_provider).
  final io.Directory? testDataDir;

  AppStore({required this.config, this.testDataDir});

  HealthData _data = HealthData();
  Uint8List? _key;
  io.Directory? _dir;
  bool _initialized = false;
  bool _loading = false;
  String? _initError;

  HealthData get data => _data;
  bool get initialized => _initialized;
  bool get loading => _loading;
  String? get initError => _initError;

  io.Directory get _appDir => _dir!;

  Future<void> init() async {
    if (_loading || _initialized) return;
    _loading = true;
    notifyListeners();
    try {
      if (testDataDir != null) {
        _dir = testDataDir;
        _dir!.createSync(recursive: true);
        _key = _ensureTestKey();
      } else {
        final docs = await getApplicationDocumentsDirectory();
        _dir = await io.Directory('${docs.path}/morphhealth').create(recursive: true);
        _key = await _ensureKey();
      }
      final service = DataService(EncryptedFileStore(_appDir));
      try {
        _data = await service.load(_key!);
      } catch (e) {
        _initError = e.toString();
        _data = HealthData();
      }
      _initialized = true;
    } catch (e) {
      _initError = e.toString();
      _data = HealthData();
      _initialized = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Uint8List _ensureTestKey() {
    // Testmodus: 32-Byte-Key aus dem alten Schlüssel ableiten.
    return Uint8List.fromList(List<int>.generate(32, (i) => (i * 7 + 3) & 0xFF));
  }

  Future<Uint8List> _ensureKey() async {
    final existing = await _secureStorage.read(key: keyId);
    if (existing != null && existing.isNotEmpty) {
      final key = base64Decode(existing);
      if (key.length == 32) return Uint8List.fromList(key);
    }
    // Neuen Zufallsschlüssel erzeugen und sichern.
    final key = randomBytes(32);
    await _secureStorage.write(key: keyId, value: base64Encode(key));
    return key;
  }

  Future<void> _persist() async {
    if (_key == null || _dir == null) return;
    final service = DataService(EncryptedFileStore(_appDir));
    await service.save(_key!, _data);
  }

  Future<void> _mutate(Future<void> Function() op) async {
    await op();
    await _persist();
    notifyListeners();
  }

  // ----- Ernährung -----

  Future<void> setNutritionEntry(NutritionEntry entry) async {
    await _mutate(() async {
      final list = List<NutritionEntry>.of(_data.nutritionEntries);
      final index = list.indexWhere((e) => e.id == entry.id);
      if (index >= 0) {
        list[index] = entry;
      } else {
        list.add(entry);
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: list,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteNutritionEntry(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries.where((e) => e.id != id).toList(),
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> addWater(WaterLog log) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: [..._data.waterLogs, log],
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteWater(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs.where((e) => e.id != id).toList(),
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> addCaffeine(CaffeineLog log) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: [..._data.caffeineLogs, log],
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteCaffeine(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs.where((e) => e.id != id).toList(),
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> toggleFavoriteCustomFood(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods.map((f) {
          if (f.id != id) return f;
          return f.copyWith(favorite: !f.favorite);
        }).toList(),
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> setCustomFood(CustomFood food) async {
    await _mutate(() async {
      final list = List<CustomFood>.of(_data.customFoods);
      final index = list.indexWhere((f) => f.id == food.id);
      if (index >= 0) {
        list[index] = food;
      } else {
        list.add(food);
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: list,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteCustomFood(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods.where((f) => f.id != id).toList(),
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  /// Favorit-Schnellzugriff für OFF-Produkte: legt ggf. ein Favorit
  /// an/umschaltet es. Ersetzt/nutzt kein eigenes Lebensmittel-Modell.
  Future<void> toggleFavoriteForProduct(FoodProduct product) async {
    await _mutate(() async {
      final list = List<CustomFood>.of(_data.customFoods);
      final index = list.indexWhere((f) => f.barcode != null && f.barcode == product.barcode && product.barcode != null);
      if (index >= 0) {
        final old = list[index];
        list[index] = old.copyWith(favorite: !old.favorite);
      } else {
        list.add(CustomFood(
          id: 'off:${product.barcode ?? product.name.hashCode}',
          name: product.name,
          sourceKind: 'off',
          brand: product.brand,
          barcode: product.barcode,
          portionSize: product.servingSize,
          portionUnit: product.servingUnit,
          per100g: product.per100g,
          favorite: true,
        ));
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: list,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  // ----- Gewicht -----

  Future<void> setWeight(WeightEntry entry) async {
    await _mutate(() async {
      final list = List<WeightEntry>.of(_data.weightEntries);
      final index = list.indexWhere((e) => e.id == entry.id);
      if (index >= 0) {
        list[index] = entry;
      } else {
        // Eine Gewichtseinheit pro Tag: Tag-Duplikate ersetzen.
        final idx2 = list.indexWhere((e) => e.date == entry.date);
        if (idx2 >= 0) {
          list[idx2] = WeightEntry(id: entry.id, date: entry.date, kg: entry.kg, time: entry.time);
        } else {
          list.add(entry);
        }
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: list,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteWeight(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries.where((e) => e.id != id).toList(),
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  // ----- Symptome -----

  Future<void> setSymptom(SymptomEntry symptom) async {
    await _mutate(() async {
      final list = List<SymptomEntry>.of(_data.symptoms);
      final index = list.indexWhere((e) => e.id == symptom.id);
      if (index >= 0) {
        list[index] = symptom;
      } else {
        list.add(symptom);
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: list,
        periods: _data.periods,
      );
    });
  }

  Future<void> deleteSymptom(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms.where((e) => e.id != id).toList(),
        periods: _data.periods,
      );
    });
  }

  // ----- Zyklus -----

  Future<void> setPeriod(PeriodRecord record) async {
    await _mutate(() async {
      final list = List<PeriodRecord>.of(_data.periods);
      final index = list.indexWhere((e) => e.id == record.id);
      if (index >= 0) {
        list[index] = record;
      } else {
        list.add(record);
      }
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: list,
      );
    });
  }

  Future<void> deletePeriod(String id) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings,
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods.where((e) => e.id != id).toList(),
      );
    });
  }

  // ----- Einstellungen -----

  Future<void> setWeightUnit(String unit) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings.copyWith(weightUnit: unit),
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> setLocale(String locale) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings.copyWith(locale: locale),
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> setOverviewSection(String key, bool visible) async {
    await _mutate(() async {
      final sections = Map<String, bool>.from(_data.settings.overviewSections);
      sections[key] = visible;
      _data = HealthData(
        settings: _data.settings.copyWith(overviewSections: sections),
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> setCycleForecastEnabled(bool enabled) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings.copyWith(cycleForecastEnabled: enabled),
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  Future<void> setTargets(DailyTargets targets) async {
    await _mutate(() async {
      _data = HealthData(
        settings: _data.settings.copyWith(targets: targets),
        customFoods: _data.customFoods,
        nutritionEntries: _data.nutritionEntries,
        waterLogs: _data.waterLogs,
        caffeineLogs: _data.caffeineLogs,
        weightEntries: _data.weightEntries,
        symptoms: _data.symptoms,
        periods: _data.periods,
      );
    });
  }

  // ----- Datenverwaltung -----

  Future<void> deleteAllData() async {
    await _mutate(() async {
      _data = HealthData();
    });
  }

  Future<void> restoreAndKeepKey(HealthData restored) async {
    await _mutate(() async {
      _data = restored;
    });
  }

  Future<Uint8List> exportPlaintextDocument() async {
    final service = DataService(EncryptedFileStore(_appDir));
    return utf8.encode(service.exportPlaintext(_data));
  }

  /// Validiert ein Import-Dokument ohne zu persistieren.
  Future<void> validateImportDocument(String text) async {
    final service = DataService(EncryptedFileStore(_appDir));
    service.import(text);
  }

  Future<void> importPlaintextDocument(String text) async {
    final service = DataService(EncryptedFileStore(_appDir));
    final data = service.import(text);
    await restoreAndKeepKey(data);
  }

  Future<Uint8List> createEncryptedBackup(String passphrase) async {
    final service = DataService(EncryptedFileStore(_appDir));
    return Uint8List.fromList(await service.createBackup(passphrase: passphrase, data: _data));
  }

  Future<void> restoreEncryptedBackup(String passphrase, Uint8List bytes) async {
    final service = DataService(EncryptedFileStore(_appDir));
    final data = await service.restoreBackup(passphrase: passphrase, backupBytes: bytes);
    await restoreAndKeepKey(data);
  }
}
