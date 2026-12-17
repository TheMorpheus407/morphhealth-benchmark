/// Fehler der Fachlogik mit stabilen, dokumentierten Codes.
library;

/// Fehler mit maschinenlesbarem [code] und menschenlesbarer [message].
class MorphHealthException implements Exception {
  MorphHealthException(this.code, this.message, {this.details});

  /// Stabiler Fehlercode (siehe README, Abschnitt „Fehlercodes“).
  final String code;

  /// Nachricht für Entwickler und Protokolle (nicht lokalisiert).
  final String message;

  /// Optionale strukturierte Zusatzinformationen.
  final Map<String, Object?>? details;

  @override
  String toString() => 'MorphHealthException($code): $message';
}

/// Codes, die der Wartungszugang und die App verwenden.
abstract final class ErrorCodes {
  static const String invalidInput = 'invalid_input';
  static const String notFound = 'not_found';
  static const String duplicate = 'duplicate';
  static const String overlap = 'overlap';
  static const String storageError = 'storage_error';
  static const String wrongKey = 'wrong_key';
  static const String cryptoError = 'crypto_error';
  static const String networkError = 'network_error';
  static const String apiError = 'api_error';
  static const String productNotFound = 'product_not_found';
  static const String onlineDisabled = 'online_disabled';
  static const String importInvalid = 'import_invalid';
  static const String unsupportedVersion = 'unsupported_version';
  static const String unknownOp = 'unknown_op';
  static const String invalidRequest = 'invalid_request';
  static const String ackRequired = 'ack_required';
  static const String internalError = 'internal_error';
  static const String usageError = 'usage_error';
  static const String ioError = 'io_error';
  static const String backupInvalid = 'backup_invalid';
  static const String backupWrongPassphrase = 'backup_wrong_passphrase';
}
