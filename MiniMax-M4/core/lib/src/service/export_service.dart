/// Vollständiger Datenexport, Import und verschlüsselte Sicherung.
library;

import 'dart:convert';

import '../crypto/backup.dart';
import '../crypto/crypto.dart';
import '../model/cycle.dart';
import '../model/diary.dart';
import '../model/food.dart';
import '../model/hydration.dart';
import '../model/nutrients.dart';
import '../model/record.dart';
import '../model/settings.dart';
import '../model/symptom.dart';
import '../model/weight.dart';
import '../storage/journal_store.dart';
import '../storage/record_codec.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/json.dart';
import 'settings_service.dart';

/// Ergebnis eines Imports.
class ImportReport {
  ImportReport({
    required this.replaced,
    required this.imported,
    required this.rejected,
    required this.warnings,
    required this.settingsReplaced,
    this.exportedAt,
    this.formatVersion,
  });

  final bool replaced;
  final Map<String, int> imported;
  final Map<String, int> rejected;
  final List<String> warnings;
  final bool settingsReplaced;
  final String? exportedAt;
  final int? formatVersion;

  int get totalImported =>
      imported.values.fold(0, (sum, value) => sum + value);

  int get totalRejected =>
      rejected.values.fold(0, (sum, value) => sum + value);

  Map<String, Object?> toJson() => <String, Object?>{
        'replaced': replaced,
        'total_imported': totalImported,
        'total_rejected': totalRejected,
        'imported': imported,
        if (totalRejected > 0) 'rejected': rejected,
        'settings_replaced': settingsReplaced,
        if (exportedAt != null) 'exported_at': exportedAt,
        if (formatVersion != null) 'format_version': formatVersion,
        'warnings': warnings,
      };
}

class ExportService {
  ExportService({
    required JournalStore store,
    required Clock clock,
    required SettingsService settings,
    CryptoService? crypto,
  })  : _store = store,
        _clock = clock,
        _settings = settings,
        _crypto = crypto ?? CryptoService();

  /// Kennung des Exportformats.
  static const String format = 'morphhealth.export';

  /// Unterstützte Formatversion.
  static const int version = 1;

  /// Zuordnung von Sammlungsnamen zu Datensatzarten.
  static const Map<String, RecordKind> collections = <String, RecordKind>{
    'foods': RecordKind.food,
    'diary': RecordKind.diary,
    'water': RecordKind.water,
    'caffeine': RecordKind.caffeine,
    'periods': RecordKind.period,
    'bleeding': RecordKind.bleeding,
    'weights': RecordKind.weight,
    'symptoms': RecordKind.symptom,
  };

  final JournalStore _store;
  final Clock _clock;
  final SettingsService _settings;
  final CryptoService _crypto;

  /// Erzeugt das vollständige Exportdokument.
  Map<String, Object?> buildDocument() {
    final byKind = <RecordKind, List<Map<String, Object?>>>{
      for (final kind in RecordKind.values) kind: <Map<String, Object?>>[],
    };
    for (final record in _store.allRecords()) {
      byKind[record.kind]!.add(record.toJson());
    }
    return <String, Object?>{
      'format': format,
      'version': version,
      'exported_at': formatInstantUtc(_clock.nowUtc()),
      'generator': <String, Object?>{
        'name': 'MorphHealth',
        'package': 'de.themorpheus.morphhealth.local',
        'core_version': '1.0.0',
      },
      'settings': _settings.settings.toJson(),
      for (final entry in collections.entries) entry.key: byKind[entry.value]!,
    };
  }

  /// Exportdokument als JSON-Text (mit Zeilenumbrüchen für Lesbarkeit).
  String buildJson() => const JsonEncoder.withIndent('  ').convert(buildDocument());

  /// Erzeugt eine verschlüsselte Sicherung des aktuellen Bestands.
  Future<Map<String, Object?>> sealBackup({
    required String passphrase,
    int iterations = kDefaultPbkdf2Iterations,
  }) async {
    return BackupEnvelope.seal(
      plaintextDocument: buildJson(),
      passphrase: passphrase,
      createdAtUtc: _clock.nowUtc(),
      crypto: _crypto,
      iterations: iterations,
    );
  }

  /// Stellt eine verschlüsselte Sicherung wieder her (ersetzt den Bestand).
  Future<ImportReport> restoreBackup({
    required Map<String, Object?> envelope,
    required String passphrase,
  }) async {
    final plaintext = await BackupEnvelope.open(
      envelope: envelope,
      passphrase: passphrase,
      crypto: _crypto,
    );
    return importJson(plaintext);
  }

  /// Übernimmt ein Exportdokument als Ersatz des Arbeitsdatenbestands.
  Future<ImportReport> importJson(String jsonText) async {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } on FormatException catch (error) {
      throw MorphHealthException(
        ErrorCodes.importInvalid,
        'Das Dokument ist kein gültiges JSON: ${error.message}',
      );
    }
    return importDocument(decoded);
  }

  /// Übernimmt ein bereits dekodiertes Exportdokument.
  Future<ImportReport> importDocument(Object? document) async {
    final root = readMap(document);
    if (root == null) {
      throw MorphHealthException(
        ErrorCodes.importInvalid,
        'Das Dokument muss ein JSON-Objekt sein.',
      );
    }
    final formatValue = readString(root['format']);
    if (formatValue != format) {
      throw MorphHealthException(
        ErrorCodes.importInvalid,
        'Unbekanntes Format "$formatValue" (erwartet "$format").',
      );
    }
    final versionValue = readInt(root['version']);
    if (versionValue == null || versionValue < 1 || versionValue > version) {
      throw MorphHealthException(
        ErrorCodes.unsupportedVersion,
        'Die Dokumentversion $versionValue wird nicht unterstützt '
            '(maximal $version).',
      );
    }

    final warnings = <String>[];
    final imported = <String, int>{};
    final rejected = <String, int>{};
    final records = <Record>[];
    final seenIds = <String>{};

    for (final key in root.keys) {
      if (key == 'format' ||
          key == 'version' ||
          key == 'exported_at' ||
          key == 'generator' ||
          key == 'settings') {
        continue;
      }
      if (!collections.containsKey(key)) {
        warnings.add('Unbekanntes Feld "$key" wurde ignoriert.');
      }
    }

    for (final entry in collections.entries) {
      final raw = root[entry.key];
      if (raw == null) {
        imported[entry.key] = 0;
        continue;
      }
      final list = readList(raw);
      if (list == null) {
        warnings.add('Das Feld "${entry.key}" ist keine Liste und wurde ignoriert.');
        imported[entry.key] = 0;
        continue;
      }
      var ok = 0;
      var bad = 0;
      for (var index = 0; index < list.length; index++) {
        final map = readMap(list[index]);
        if (map == null) {
          bad++;
          warnings.add('${entry.key}[$index]: kein JSON-Objekt.');
          continue;
        }
        try {
          final record = recordFromJson(entry.value, map);
          if (!seenIds.add(record.id)) {
            bad++;
            warnings.add(
              '${entry.key}[$index]: doppelte Kennung ${record.id} wurde übersprungen.',
            );
            continue;
          }
          records.add(record);
          ok++;
        } on MorphHealthException catch (error) {
          bad++;
          warnings.add('${entry.key}[$index]: ${error.message}');
        } catch (error) {
          bad++;
          warnings.add('${entry.key}[$index]: unerwarteter Fehler ($error).');
        }
      }
      imported[entry.key] = ok;
      if (bad > 0) rejected[entry.key] = bad;
    }

    var settingsReplaced = false;
    final rawSettings = readMap(root['settings']);
    if (rawSettings != null) {
      try {
        final settings = AppSettings.fromJson(rawSettings);
        if (!seenIds.add(settings.id)) {
          records.removeWhere((record) => record.id == settings.id);
        }
        records.add(settings);
        settingsReplaced = true;
      } on MorphHealthException catch (error) {
        warnings.add('Einstellungen wurden verworfen: ${error.message}');
      }
    }
    if (!settingsReplaced) {
      records.add(AppSettings.defaults(now: _clock.nowUtc()));
    }

    await _store.replaceAll(records);
    // Sicherstellen, dass die Einstellungen nach dem Ersetzen vorliegen.
    await _settings.ensure();

    return ImportReport(
      replaced: true,
      imported: imported,
      rejected: rejected,
      warnings: warnings,
      settingsReplaced: settingsReplaced,
      exportedAt: readString(root['exported_at']),
      formatVersion: versionValue,
    );
  }

  /// Kleines, vollständig gültiges Beispieldokument (für `describe` und Tests).
  Map<String, Object?> exampleDocument() {
    final created = DateTime.utc(2026, 1, 15, 8, 30);
    final updated = DateTime.utc(2026, 1, 15, 8, 30);
    final food = FoodItem(
      id: 'beispiel-lebensmittel-1',
      name: 'Haferflocken',
      names: const <String, String>{'de': 'Haferflocken', 'en': 'Rolled oats'},
      brand: 'Beispielmarke',
      barcode: '0000000000000',
      source: FoodSource.custom,
      per100g: const <Nutrient, double>{
        Nutrient.energyKcal: 372,
        Nutrient.protein: 13.5,
        Nutrient.carbohydrates: 58.7,
        Nutrient.fat: 7,
        Nutrient.saturatedFat: 1.3,
        Nutrient.sugar: 0.7,
        Nutrient.fiber: 10,
        Nutrient.salt: 0.02,
        Nutrient.sodium: 8,
        Nutrient.iron: 4.3,
        Nutrient.magnesium: 5.8,
        Nutrient.vitaminB1: 0.6,
      },
      perPortion: const <Nutrient, double>{
        Nutrient.energyKcal: 111.6,
        Nutrient.protein: 4.05,
        Nutrient.carbohydrates: 17.61,
        Nutrient.fat: 2.1,
      },
      portionGrams: 30,
      portionLabel: '1 Portion (30 g)',
      isFavorite: true,
      createdAt: created,
      updatedAt: updated,
    );
    final entry = DiaryEntry(
      id: 'beispiel-eintrag-1',
      foodId: food.id,
      foodName: 'Haferflocken',
      brand: 'Beispielmarke',
      quantity: 60,
      unit: QuantityUnit.g,
      meal: MealType.breakfast,
      date: LocalDate.parse('2026-01-15'),
      time: '08:10',
      nutrients: const <Nutrient, double>{
        Nutrient.energyKcal: 223.2,
        Nutrient.protein: 8.1,
        Nutrient.carbohydrates: 35.22,
        Nutrient.fat: 4.2,
        Nutrient.fiber: 6,
      },
      createdAt: created,
      updatedAt: updated,
    );
    final water = WaterLog(
      id: 'beispiel-wasser-1',
      date: LocalDate.parse('2026-01-15'),
      time: '08:00',
      amountMl: 250,
      createdAt: created,
      updatedAt: updated,
    );
    final caffeine = CaffeineLog(
      id: 'beispiel-koffein-1',
      date: LocalDate.parse('2026-01-15'),
      time: '09:00',
      amountMg: 90,
      label: 'Filterkaffee',
      createdAt: created,
      updatedAt: updated,
    );
    final period = Period(
      id: 'beispiel-periode-1',
      startDate: LocalDate.parse('2025-12-18'),
      endDate: LocalDate.parse('2025-12-22'),
      notes: 'Beispielnotiz',
      createdAt: created,
      updatedAt: updated,
    );
    final bleeding = BleedingDay(
      id: 'beispiel-blutung-1',
      date: LocalDate.parse('2025-12-19'),
      intensity: FlowIntensity.medium,
      periodId: period.id,
      createdAt: created,
      updatedAt: updated,
    );
    final weight = WeightEntry.fromInput(
      id: 'beispiel-gewicht-1',
      date: LocalDate.parse('2026-01-15'),
      value: 72.4,
      unit: WeightUnit.kg,
      createdAt: created,
      updatedAt: updated,
    );
    final symptom = SymptomEntry(
      id: 'beispiel-symptom-1',
      name: 'Kopfschmerzen',
      intensity: 4,
      date: LocalDate.parse('2026-01-15'),
      time: '19:30',
      note: 'nach dem Sport',
      createdAt: created,
      updatedAt: updated,
    );
    final settings = AppSettings(
      locale: 'de',
      weightUnit: WeightUnit.kg,
      areasVisible: const <Area, bool>{
        Area.nutrition: true,
        Area.cycle: true,
        Area.weight: true,
        Area.symptoms: true,
      },
      goals: const Goals(
        waterMl: 2000,
        energyKcal: 2100,
        proteinG: 80,
        carbohydratesG: 230,
        fatG: 70,
      ),
      onlineSearchEnabled: true,
      cycleForecastEnabled: true,
      theme: ThemeSetting.system,
      createdAt: created,
      updatedAt: updated,
    );
    return <String, Object?>{
      'format': format,
      'version': version,
      'exported_at': formatInstantUtc(created),
      'generator': <String, Object?>{
        'name': 'MorphHealth',
        'package': 'de.themorpheus.morphhealth.local',
        'core_version': '1.0.0',
      },
      'settings': settings.toJson(),
      'foods': <Map<String, Object?>>[food.toJson()],
      'diary': <Map<String, Object?>>[entry.toJson()],
      'water': <Map<String, Object?>>[water.toJson()],
      'caffeine': <Map<String, Object?>>[caffeine.toJson()],
      'periods': <Map<String, Object?>>[period.toJson()],
      'bleeding': <Map<String, Object?>>[bleeding.toJson()],
      'weights': <Map<String, Object?>>[weight.toJson()],
      'symptoms': <Map<String, Object?>>[symptom.toJson()],
    };
  }
}
