import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

/// Ein über die Dokumentauswahl geöffnetes Dokument.
class PickedDocument {
  const PickedDocument({
    required this.name,
    required this.bytes,
    required this.size,
  });

  final String name;
  final Uint8List bytes;
  final int size;

  /// Inhalt als UTF-8-Text.
  String get text => utf8.decode(bytes);
}

/// Ein über die Dokumentauswahl gespeichertes Dokument.
class SavedDocument {
  const SavedDocument({
    required this.name,
    required this.size,
    this.uri,
  });

  final String name;
  final int size;
  final String? uri;
}

/// Kennzahlen des lokalen Speichers für die Anzeige in den Einstellungen.
class StorageInfo {
  const StorageInfo({
    required this.dataDir,
    required this.journalFile,
    required this.journalBytes,
    required this.keyWrapPresent,
    required this.keystore,
    required this.keystoreAlias,
  });

  final String dataDir;
  final String journalFile;
  final int journalBytes;
  final bool keyWrapPresent;
  final String keystore;
  final String keystoreAlias;
}

/// Plattformfunktionen, die Dart nicht selbst erbringen kann.
abstract class PlatformApi {
  /// Privates Datenverzeichnis der Installation.
  Future<String> dataDirectory();

  /// Lädt den Datenschlüssel oder erzeugt ihn beim ersten Start.
  Future<Uint8List> loadOrCreateDataKey();

  /// Vernichtet den Datenschlüssel und erzeugt einen neuen.
  Future<Uint8List> resetDataKey({required bool deleteJournal});

  /// Kennzahlen des lokalen Speichers.
  Future<StorageInfo> storageInfo();

  /// Öffnet die Dokumentauswahl zum Lesen. Gibt null bei Abbruch zurück.
  Future<PickedDocument?> readDocument({
    List<String> mimeTypes = const <String>['*/*'],
  });

  /// Öffnet die Dokumentauswahl zum Schreiben. Gibt null bei Abbruch zurück.
  Future<SavedDocument?> writeDocument({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  });
}

/// Implementierung über einen MethodChannel zur Android-Plattform.
class MethodChannelPlatformApi implements PlatformApi {
  MethodChannelPlatformApi([MethodChannel? channel])
      : _channel = channel ?? const MethodChannel(channelName);

  /// Name des MethodChannels.
  static const String channelName = 'de.themorpheus.morphhealth.local/platform';

  final MethodChannel _channel;

  @override
  Future<String> dataDirectory() async {
    final value = await _invoke<String>('dataDirectory');
    if (value == null || value.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Die Plattform hat kein Datenverzeichnis geliefert.',
      );
    }
    return value;
  }

  @override
  Future<Uint8List> loadOrCreateDataKey() async {
    final value = await _invoke<Uint8List>('loadOrCreateDataKey');
    if (value == null || value.length != kDataKeyLength) {
      throw MorphHealthException(
        ErrorCodes.cryptoError,
        'Die Plattform hat keinen gültigen Datenschlüssel geliefert.',
      );
    }
    return value;
  }

  @override
  Future<Uint8List> resetDataKey({required bool deleteJournal}) async {
    final value = await _invoke<Uint8List>(
      'resetDataKey',
      <String, Object?>{'delete_journal': deleteJournal},
    );
    if (value == null || value.length != kDataKeyLength) {
      throw MorphHealthException(
        ErrorCodes.cryptoError,
        'Die Plattform hat keinen gültigen Datenschlüssel geliefert.',
      );
    }
    return value;
  }

  @override
  Future<StorageInfo> storageInfo() async {
    final raw = await _invoke<Map<Object?, Object?>>('storageInfo');
    if (raw == null) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Die Plattform hat keine Speicherinformationen geliefert.',
      );
    }
    return StorageInfo(
      dataDir: _string(raw['data_dir']),
      journalFile: _string(raw['journal_file']),
      journalBytes: _int(raw['journal_bytes']),
      keyWrapPresent: raw['key_wrap_present'] == true,
      keystore: _string(raw['keystore']),
      keystoreAlias: _string(raw['keystore_alias']),
    );
  }

  @override
  Future<PickedDocument?> readDocument({
    List<String> mimeTypes = const <String>['*/*'],
  }) async {
    final raw = await _invoke<Map<Object?, Object?>>(
      'readDocument',
      <String, Object?>{'mime_types': mimeTypes},
    );
    if (raw == null) return null;
    final bytes = raw['bytes'];
    if (bytes is! Uint8List) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Das Dokument konnte nicht gelesen werden.',
      );
    }
    return PickedDocument(
      name: _string(raw['name']),
      bytes: bytes,
      size: _int(raw['size']),
    );
  }

  @override
  Future<SavedDocument?> writeDocument({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final raw = await _invoke<Map<Object?, Object?>>(
      'writeDocument',
      <String, Object?>{
        'name': fileName,
        'mime_type': mimeType,
        'bytes': bytes,
      },
    );
    if (raw == null) return null;
    return SavedDocument(
      name: _string(raw['name']),
      size: _int(raw['size']),
      uri: raw['uri'] is String ? raw['uri'] as String : null,
    );
  }

  Future<T?> _invoke<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw MorphHealthException(
        error.code,
        error.message ?? 'Die Plattformoperation ist fehlgeschlagen.',
      );
    } on MissingPluginException {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Die Plattformverbindung ist nicht verfügbar.',
      );
    }
  }

  static String _string(Object? value) => value is String ? value : '';

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return 0;
  }
}
