/// Fassade der Fachlogik.
///
/// Die Flutter-App und der Wartungszugang `mh` öffnen beide eine
/// [MorphHealth]-Instanz auf demselben Datenverzeichnis und rufen dieselben
/// Dienste auf. Es gibt keine zweite Implementierung.
library;

import 'dart:io';
import 'dart:typed_data';

import 'crypto/crypto.dart';
import 'food/off_client.dart';
import 'service/cycle_service.dart';
import 'service/export_service.dart';
import 'service/food_search_service.dart';
import 'service/history_service.dart';
import 'service/nutrition_service.dart';
import 'service/settings_service.dart';
import 'service/symptom_service.dart';
import 'service/weight_service.dart';
import 'storage/journal_store.dart';
import 'util/clock.dart';
import 'util/dates.dart';

/// Version der Kernbibliothek.
const String kCoreVersion = '1.0.0';

class MorphHealth {
  MorphHealth._({
    required this.store,
    required this.clock,
    required this.settings,
    required this.nutrition,
    required this.cycle,
    required this.weight,
    required this.symptoms,
    required this.history,
    required this.export,
    required this.foodSearch,
    required this.foodClient,
  });

  final JournalStore store;
  final Clock clock;
  final SettingsService settings;
  final NutritionService nutrition;
  final CycleService cycle;
  final WeightService weight;
  final SymptomService symptoms;
  final HistoryService history;
  final ExportService export;
  final FoodSearchService foodSearch;
  final OffClient? foodClient;

  /// Öffnet den Datenbestand in [dataDir] mit dem 32-Byte-Schlüssel [key].
  static Future<MorphHealth> open({
    required Directory dataDir,
    required Uint8List key,
    Clock? clock,
    OffClient? foodClient,
    CryptoService? crypto,
  }) async {
    final effectiveClock = clock ?? const SystemClock();
    final store = await JournalStore.open(
      directory: dataDir,
      key: key,
      crypto: crypto,
      clock: effectiveClock,
    );
    final settings = SettingsService(store: store, clock: effectiveClock);
    // Stellt sicher, dass ein Einstellungsdatensatz existiert.
    await settings.ensure();
    final nutrition = NutritionService(
      store: store,
      clock: effectiveClock,
      settings: settings,
    );
    return MorphHealth._(
      store: store,
      clock: effectiveClock,
      settings: settings,
      nutrition: nutrition,
      cycle: CycleService(store: store, clock: effectiveClock, settings: settings),
      weight: WeightService(store: store, clock: effectiveClock),
      symptoms: SymptomService(store: store, clock: effectiveClock),
      history: HistoryService(store: store),
      export: ExportService(
        store: store,
        clock: effectiveClock,
        settings: settings,
        crypto: crypto,
      ),
      foodSearch: FoodSearchService(
        nutrition: nutrition,
        settings: settings,
        client: foodClient,
      ),
      foodClient: foodClient,
    );
  }

  /// Heutiges Datum der fachlichen Uhr.
  LocalDate get today => LocalDate.fromDateTime(clock.now());

  /// Warnungen aus der Wiederherstellung des Datenspeichers.
  List<String> get recoveryWarnings => store.recoveryWarnings;

  /// Löscht den gesamten lokalen Datenbestand und legt Voreinstellungen an.
  Future<void> deleteAllData() async {
    await store.wipe();
    await settings.reset();
  }

  /// Anzahl der gespeicherten Datensätze je Art.
  Map<String, int> recordCounts() {
    final counts = <String, int>{};
    for (final record in store.allRecords()) {
      counts[record.kind.key] = (counts[record.kind.key] ?? 0) + 1;
    }
    return counts;
  }

  Future<void> close() async {
    foodClient?.close();
    await store.close();
  }
}
