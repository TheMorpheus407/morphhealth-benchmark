import 'dart:io';

import 'package:flutter/services.dart';

import '../core/services/food_api_client.dart';

class VaultBootstrapInfo {
  const VaultBootstrapInfo({required this.dataDir, required this.masterKey});

  final String dataDir;
  final Uint8List masterKey;
}

class SavedDocumentResult {
  const SavedDocumentResult({required this.uri, required this.name});

  final String uri;
  final String name;
}

class OpenedDocumentResult {
  const OpenedDocumentResult({
    required this.uri,
    required this.name,
    required this.bytes,
  });

  final String uri;
  final String name;
  final Uint8List bytes;
}

/// Bridge to Android native APIs in `MainActivity.kt`:
/// - AndroidKeyStore AES-256-GCM wrapping of the 32-byte vault master key
/// - Storage Access Framework (`ACTION_CREATE_DOCUMENT` / `ACTION_OPEN_DOCUMENT`)
/// - Android native `HttpsURLConnection` honoring the Android system CA store
class AndroidPlatformBridge {
  static const MethodChannel _channel =
      MethodChannel('de.themorpheus.morphhealth/platform');

  Future<VaultBootstrapInfo> getVaultInfo() async {
    final result = await _channel.invokeMapMethod<String, dynamic>('getVaultInfo');
    if (result == null) {
      throw StateError('Failed to obtain vault info from Android platform');
    }
    final dataDir = result['dataDir'] as String;
    final key = result['key'] as Uint8List;
    return VaultBootstrapInfo(dataDir: dataDir, masterKey: key);
  }

  Future<Uint8List> rotateMasterKey() async {
    final key = await _channel.invokeMethod<Uint8List>('rotateMasterKey');
    if (key == null || key.length != 32) {
      throw StateError('Failed to rotate master key');
    }
    return key;
  }

  /// Opens Android SAF document creation dialog and writes [bytes].
  /// Returns `null` if the user cancels.
  Future<SavedDocumentResult?> createDocument({
    required String suggestedName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'createDocument',
      {
        'suggestedName': suggestedName,
        'mimeType': mimeType,
        'bytes': bytes,
      },
    );
    if (res == null) return null;
    return SavedDocumentResult(
      uri: (res['uri'] as String?) ?? '',
      name: (res['name'] as String?) ?? suggestedName,
    );
  }

  /// Opens Android SAF document picker and reads file bytes.
  /// Returns `null` if the user cancels.
  Future<OpenedDocumentResult?> openDocument({List<String>? mimeTypes}) async {
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'openDocument',
      {
        'mimeTypes': ?mimeTypes,
      },
    );
    if (res == null) return null;
    return OpenedDocumentResult(
      uri: (res['uri'] as String?) ?? '',
      name: (res['name'] as String?) ?? 'document',
      bytes: res['bytes'] as Uint8List,
    );
  }

  Future<FoodHttpResponse> httpsGet(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'httpsGet',
        {
          'url': uri.toString(),
          'headers': headers,
          'timeoutMs': timeout.inMilliseconds,
        },
      );
      if (res == null) {
        throw const FoodApiException('empty_response', 'Empty HTTP response.');
      }
      return FoodHttpResponse(
        statusCode: (res['statusCode'] as num).toInt(),
        body: (res['body'] as String?) ?? '',
      );
    } on PlatformException catch (e) {
      throw FoodApiException(
        e.code.toLowerCase(),
        e.message ?? 'HTTPS request failed',
      );
    }
  }
}

/// HTTPS transport that uses Android's native `HttpsURLConnection` (honoring
/// Android Conscrypt & system CA store without bypassing TLS) on Android,
/// falling back to `dart:io` [DartIoFoodHttpTransport] on non-Android platforms.
class PlatformFoodHttpTransport implements FoodHttpTransport {
  PlatformFoodHttpTransport(this._bridge);

  final AndroidPlatformBridge _bridge;
  final DartIoFoodHttpTransport _fallback = DartIoFoodHttpTransport();

  @override
  Future<FoodHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  }) {
    if (Platform.isAndroid) {
      return _bridge.httpsGet(uri, headers: headers, timeout: timeout);
    }
    return _fallback.get(uri, headers: headers, timeout: timeout);
  }
}
