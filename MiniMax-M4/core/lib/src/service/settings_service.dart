/// Verwaltung der Einstellungen.
library;

import '../model/settings.dart';
import '../storage/journal_store.dart';
import '../util/clock.dart';
import '../util/errors.dart';

class SettingsService {
  SettingsService({required JournalStore store, required Clock clock})
      : _store = store,
        _clock = clock;

  final JournalStore _store;
  final Clock _clock;
  Future<void>? _pendingWrite;

  /// Aktuelle Einstellungen.
  ///
  /// Fehlt der Datensatz, werden die Voreinstellungen zurückgegeben und das
  /// Anlegen wird in die Schreibwarteschlange des Speichers eingereiht.
  /// [ensure] wartet auf den Abschluss.
  AppSettings get settings {
    final existing = _store.byId<AppSettings>(AppSettings.fixedId);
    if (existing != null) return existing;
    final defaults = AppSettings.defaults(now: _clock.nowUtc());
    _pendingWrite ??= _store.put(defaults);
    return defaults;
  }

  /// Stellt sicher, dass ein Einstellungsdatensatz gespeichert ist.
  Future<AppSettings> ensure() async {
    final current = settings;
    final pending = _pendingWrite;
    if (pending != null) {
      _pendingWrite = null;
      await pending;
      return _store.byId<AppSettings>(AppSettings.fixedId) ?? current;
    }
    return current;
  }

  /// Wendet [change] auf die Einstellungen an und speichert sie.
  Future<AppSettings> update(AppSettings Function(AppSettings current) change) async {
    final current = settings;
    final next = change(current).copyWith(updatedAt: _clock.nowUtc());
    if (next.locale != 'de' && next.locale != 'en') {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Unbekannte Sprache "${next.locale}".',
      );
    }
    await _store.put(next);
    return next;
  }

  /// Setzt die Einstellungen auf die Voreinstellungen zurück.
  Future<AppSettings> reset() async {
    final defaults = AppSettings.defaults(now: _clock.nowUtc());
    await _store.put(defaults);
    return defaults;
  }
}
