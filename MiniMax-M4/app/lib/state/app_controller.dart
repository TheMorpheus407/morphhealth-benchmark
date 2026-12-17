import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:morphhealth_core/morphhealth_core.dart' hide ChangeNotifier;

import '../platform/platform_bridge.dart';

/// Konfiguration der Lebensmittel-API.
///
/// Die Werte werden beim Bauen aus ENVIRONMENT.json übergeben
/// (MH_FOOD_BASE_URL, MH_FOOD_USER_AGENT). Ohne diese Werte verwendet die
/// App den Ursprung einer normalen Produktinstallation.
class FoodApiConfig {
  const FoodApiConfig({required this.baseUrl, required this.userAgent});

  /// Aus den Build-Definitionen gelesene Konfiguration.
  const FoodApiConfig.fromEnvironment()
      : baseUrl = compiledBaseUrl,
        userAgent = compiledUserAgent;

  static const String compiledBaseUrl = String.fromEnvironment(
    'MH_FOOD_BASE_URL',
    defaultValue: OffClient.defaultBaseUrl,
  );

  static const String compiledUserAgent = String.fromEnvironment(
    'MH_FOOD_USER_AGENT',
    defaultValue: 'MorphHealth/1.0 (Android; de.themorpheus.morphhealth.local)',
  );

  final String baseUrl;
  final String userAgent;
}

/// Zustand der Anwendung: geöffneter Datenbestand und ausgewählter Tag.
///
/// Der Speicher meldet jede Änderung; der Controller gibt sie an die
/// Oberfläche weiter. Alle Bildschirme lesen ihre Daten synchron aus den
/// Diensten der Kernbibliothek.
class AppController extends ChangeNotifier {
  AppController._({required PlatformApi platform, required this.foodConfig})
      : _platform = platform;

  /// Öffnet den Datenbestand. Wirft [MorphHealthException], wenn der
  /// Schlüssel oder der Speicher nicht verfügbar ist.
  static Future<AppController> open({
    required PlatformApi platform,
    FoodApiConfig foodConfig = const FoodApiConfig.fromEnvironment(),
  }) async {
    final controller = AppController._(
      platform: platform,
      foodConfig: foodConfig,
    );
    try {
      controller._dataDir = Directory(await platform.dataDirectory());
      controller._key = await platform.loadOrCreateDataKey();
      await controller._openApp();
      controller._selectedDate = controller._app!.today;
    } catch (_) {
      await controller._disposeApp();
      rethrow;
    }
    return controller;
  }

  final PlatformApi _platform;
  final FoodApiConfig foodConfig;

  late Directory _dataDir;
  late Uint8List _key;
  MorphHealth? _app;
  LocalDate? _selectedDate;
  int _revision = 0;

  /// Wartende Datenoperationen und Belegung der Warteschlange.
  final Queue<Completer<void>> _waiting = Queue<Completer<void>>();
  bool _busy = false;

  /// Ob der Datenbestand geöffnet ist.
  bool get isOpen => _app != null;

  /// Die geöffnete Fachlogik.
  MorphHealth get app => _app!;

  /// Aktuelle Einstellungen.
  AppSettings get settings => app.settings.settings;

  /// Heutiges Datum der fachlichen Uhr.
  LocalDate get today => app.today;

  /// Der in der Oberfläche ausgewählte Tag.
  LocalDate get selectedDate => _selectedDate ?? today;

  /// Zähler, der sich bei jeder Datenänderung erhöht.
  int get revision => _revision;

  /// Warnungen aus der Wiederherstellung des Speichers.
  List<String> get recoveryWarnings => app.recoveryWarnings;

  /// Zugriff auf die Plattformfunktionen (Dokumentauswahl, Schlüssel).
  PlatformApi get platform => _platform;

  /// Ursprung der Lebensmittel-API.
  String get foodOrigin => app.foodClient?.baseUrl ?? '';

  /// Ob die Online-Suche verwendet werden darf.
  bool get onlineAllowed => app.foodSearch.onlineAllowed;

  void selectDate(LocalDate date) {
    if (date == _selectedDate) return;
    _selectedDate = date;
    notifyListeners();
  }

  void selectToday() => selectDate(today);

  void stepDate(int days) => selectDate(selectedDate.addDays(days));

  // -------------------------------------------------------- Einstellungen

  /// Ändert die Einstellungen. Bei einem Sprachwechsel wird der
  /// Lebensmittel-Client mit der neuen Sprache neu geöffnet.
  ///
  /// Die Operation wird nach allen zuvor gestarteten Datenoperationen
  /// ausgeführt. Schnelle Eingaben hintereinander können sich dadurch nicht
  /// gegenseitig in die Quere kommen.
  Future<void> updateSettings(
    AppSettings Function(AppSettings current) change,
  ) {
    return _serialize(() async {
      final before = settings.locale;
      await app.settings.update(change);
      if (settings.locale != before) {
        await _reopen();
      } else {
        notifyListeners();
      }
    });
  }

  // ------------------------------------------------------ Datenoperationen

  /// Vollständiger Export als JSON-Text.
  String exportJson() => app.export.buildJson();

  /// Übernimmt ein Exportdokument als Ersatz des Bestands.
  Future<ImportReport> importJson(String jsonText) {
    return _serialize(() async {
      final report = await app.export.importJson(jsonText);
      await _syncClientLocale();
      notifyListeners();
      return report;
    });
  }

  /// Erzeugt eine verschlüsselte Sicherung.
  ///
  /// Die Schlüsselableitung läuft in einem eigenen Isolat, damit die
  /// Oberfläche währenddessen bedienbar bleibt.
  Future<Map<String, Object?>> createBackup(String passphrase) async {
    final document = app.export.buildJson();
    final now = app.clock.nowUtc();
    return _sealBackupInIsolate(
      document: document,
      passphrase: passphrase,
      createdAtUtc: now,
    );
  }

  /// Stellt eine verschlüsselte Sicherung wieder her.
  Future<ImportReport> restoreBackup({
    required Map<String, Object?> envelope,
    required String passphrase,
  }) {
    return _serialize(() async {
      final plaintext = await _openBackupInIsolate(
        envelope: envelope,
        passphrase: passphrase,
      );
      final report = await app.export.importJson(plaintext);
      await _syncClientLocale();
      notifyListeners();
      return report;
    });
  }

  /// Löscht den gesamten lokalen Datenbestand und vernichtet den
  /// Datenschlüssel. Danach beginnt die Installation mit einem leeren,
  /// frisch verschlüsselten Bestand.
  Future<void> deleteAllData() {
    return _serialize(() async {
      await _disposeApp();
      final previousKey = _key;
      _key = await _platform.resetDataKey(deleteJournal: true);
      previousKey.fillRange(0, previousKey.length, 0);
      await _openApp();
      _selectedDate = app.today;
      _revision++;
      notifyListeners();
    });
  }

  /// Kennzahlen des lokalen Speichers.
  Future<StorageInfo> storageInfo() => _platform.storageInfo();

  // --------------------------------------------------------------- Intern

  Future<MorphHealth> _createApp(String locale) {
    return MorphHealth.open(
      dataDir: _dataDir,
      key: _key,
      foodClient: OffClient(
        baseUrl: foodConfig.baseUrl,
        userAgent: foodConfig.userAgent,
        locale: locale,
      ),
    );
  }

  /// Führt [action] nach allen zuvor gestarteten Datenoperationen aus.
  ///
  /// Die erste Operation startet unmittelbar in der Zone des Aufrufers; weitere
  /// Aufrufe warten auf ihren Vorgänger und setzen danach in ihrer eigenen
  /// Zone fort. Bewusst keine Verkettung über `Future.then`: Eine solche Kette
  /// plant Fortsetzungen in der Zone des Vorgängers ein und bleibt hängen,
  /// wenn der Aufrufer in einer anderen Zone wartet (etwa in Tests mit
  /// künstlicher Zeit).
  ///
  /// Die Warteschlange darf nicht aus einer laufenden Aktion heraus erneut
  /// betreten werden.
  Future<T> _serialize<T>(Future<T> Function() action) async {
    if (_busy) {
      final completer = Completer<void>();
      _waiting.add(completer);
      await completer.future;
    }
    _busy = true;
    try {
      return await action();
    } finally {
      _busy = false;
      if (_waiting.isNotEmpty) {
        _waiting.removeFirst().complete();
      }
    }
  }

  /// Öffnet den Datenbestand. Ist [localeHint] bekannt, wird der
  /// Lebensmittel-Client direkt mit dieser Sprache geöffnet.
  Future<void> _openApp({String? localeHint}) async {
    var app = await _createApp(localeHint ?? 'de');
    final locale = app.settings.settings.locale;
    if (localeHint == null && locale != 'de') {
      await app.close();
      app = await _createApp(locale);
    }
    _app = app;
    app.store.addListener(_onStoreChanged);
  }

  Future<void> _reopen() async {
    final previous = _app;
    final locale = settings.locale;
    if (previous != null) {
      previous.store.removeListener(_onStoreChanged);
      await previous.close();
    }
    await _openApp(localeHint: locale);
    _revision++;
    notifyListeners();
  }

  Future<void> _syncClientLocale() async {
    final client = _app?.foodClient;
    if (client != null && client.locale != settings.locale) {
      await _reopen();
    }
  }

  Future<void> _disposeApp() async {
    final previous = _app;
    _app = null;
    if (previous != null) {
      previous.store.removeListener(_onStoreChanged);
      await previous.close();
    }
  }

  void _onStoreChanged() {
    _revision++;
    notifyListeners();
  }

  @override
  void dispose() {
    final previous = _app;
    _app = null;
    if (previous != null) {
      previous.store.removeListener(_onStoreChanged);
      previous.close();
    }
    super.dispose();
  }
}

// Die beiden Hilfsfunktionen stehen bewusst auf Dateiebene: Ein Isolat darf
// nur sendbare Objekte empfangen. Eine innerhalb einer asynchronen Methode
// erzeugte Closure trägt deren Kontext mit (unter anderem ein Future) und
// lässt sich deshalb nicht an ein Isolat übergeben.

/// Versiegelt das Exportdokument in einem eigenen Isolat.
Future<Map<String, Object?>> _sealBackupInIsolate({
  required String document,
  required String passphrase,
  required DateTime createdAtUtc,
}) {
  return Isolate.run(
    () => BackupEnvelope.seal(
      plaintextDocument: document,
      passphrase: passphrase,
      createdAtUtc: createdAtUtc,
    ),
  );
}

/// Entschlüsselt einen Sicherungsumschlag in einem eigenen Isolat.
Future<String> _openBackupInIsolate({
  required Map<String, Object?> envelope,
  required String passphrase,
}) {
  // Flache Kopie, damit nur die reinen JSON-Werte übergeben werden.
  final plain = Map<String, Object?>.from(envelope);
  return Isolate.run(
    () => BackupEnvelope.open(envelope: plain, passphrase: passphrase),
  );
}
