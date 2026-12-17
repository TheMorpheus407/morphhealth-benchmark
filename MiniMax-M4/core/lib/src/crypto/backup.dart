/// Verschlüsselte Sicherung.
///
/// Eine Sicherung ist ein JSON-Umschlag, dessen Klartext das vollständige
/// Exportdokument ist. Der Schlüssel wird aus der Passphrase mit
/// PBKDF2-HMAC-SHA256 abgeleitet; die Nutzlast wird mit AES-256-GCM
/// verschlüsselt und authentisiert.
library;

import 'dart:convert';
import 'dart:typed_data';

import '../util/errors.dart';
import '../util/ids.dart';
import '../util/json.dart';
import 'crypto.dart';

class BackupEnvelope {
  const BackupEnvelope._();

  /// Kennung des Formats.
  static const String format = 'morphhealth.backup';

  /// Unterstützte Version.
  static const int version = 1;

  /// Zusatzdaten der AEAD-Verschlüsselung.
  static const String aad = 'morphhealth.backup.v1';

  /// Erzeugt einen Sicherungsumschlag für [plaintextDocument].
  static Future<Map<String, Object?>> seal({
    required String plaintextDocument,
    required String passphrase,
    required DateTime createdAtUtc,
    CryptoService? crypto,
    int iterations = kDefaultPbkdf2Iterations,
  }) async {
    final service = crypto ?? CryptoService();
    _validatePassphrase(passphrase);
    final salt = randomBytes(16);
    final key = service.deriveKey(
      passphrase: utf8.encode(passphrase),
      salt: salt,
      iterations: iterations,
    );
    final sealed = await service.seal(
      key,
      utf8.encode(plaintextDocument),
      aad: aad,
    );
    return <String, Object?>{
      'format': format,
      'version': version,
      'created_at': _formatUtc(createdAtUtc),
      'cipher': 'aes-256-gcm',
      'kdf': <String, Object?>{
        'algorithm': 'pbkdf2-hmac-sha256',
        'iterations': iterations,
        'salt': base64.encode(salt),
        'key_length': kDataKeyLength,
      },
      'aad': aad,
      'nonce': base64.encode(sealed.sublist(0, kNonceLength)),
      'ciphertext': base64.encode(sealed.sublist(kNonceLength, sealed.length - kMacLength)),
      'mac': base64.encode(sealed.sublist(sealed.length - kMacLength)),
      'plaintext_format': 'morphhealth.export',
    };
  }

  /// Entschlüsselt einen Umschlag und gibt das Exportdokument zurück.
  static Future<String> open({
    required Map<String, Object?> envelope,
    required String passphrase,
    CryptoService? crypto,
  }) async {
    final service = crypto ?? CryptoService();
    final formatValue = readString(envelope['format']);
    if (formatValue != format) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Die Datei ist keine MorphHealth-Sicherung (format="$formatValue").',
      );
    }
    final versionValue = readInt(envelope['version']);
    if (versionValue == null || versionValue > version) {
      throw MorphHealthException(
        ErrorCodes.unsupportedVersion,
        'Die Sicherung verwendet Version $versionValue; unterstützt wird maximal $version.',
      );
    }
    final kdf = readMap(envelope['kdf']);
    final iterations = readInt(kdf?['iterations']);
    final saltText = readString(kdf?['salt']);
    final nonceText = readString(envelope['nonce']);
    final cipherText = readString(envelope['ciphertext']);
    final macText = readString(envelope['mac']);
    if (iterations == null ||
        iterations < 1000 ||
        iterations > 10000000 ||
        saltText == null ||
        nonceText == null ||
        cipherText == null ||
        macText == null) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Die Sicherung enthält unvollständige KDF- oder Chiffre-Angaben.',
      );
    }
    final salt = CryptoService.fromBase64(saltText);
    final nonce = CryptoService.fromBase64(nonceText);
    final body = CryptoService.fromBase64(cipherText);
    final mac = CryptoService.fromBase64(macText);
    if (salt == null || nonce == null || body == null || mac == null) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Die Sicherung enthält ungültige Base64-Daten.',
      );
    }
    if (nonce.length != kNonceLength || mac.length != kMacLength) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Nonce oder MAC haben eine unerwartete Länge.',
      );
    }
    final aadValue = readString(envelope['aad']) ?? aad;
    final key = service.deriveKey(
      passphrase: utf8.encode(passphrase),
      salt: salt,
      iterations: iterations,
    );
    final total = kNonceLength + body.length + kMacLength;
    final sealed = Uint8List(total)
      ..setRange(0, kNonceLength, nonce)
      ..setRange(kNonceLength, kNonceLength + body.length, body)
      ..setRange(kNonceLength + body.length, total, mac);
    final clear = await service.open(key, sealed, aad: aadValue);
    if (clear == null) {
      throw MorphHealthException(
        ErrorCodes.backupWrongPassphrase,
        'Die Passphrase ist falsch oder die Sicherung wurde verändert.',
      );
    }
    try {
      return utf8.decode(clear);
    } catch (_) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Der entschlüsselte Inhalt ist kein gültiges UTF-8-Dokument.',
      );
    }
  }

  static void _validatePassphrase(String passphrase) {
    if (passphrase.length < 8) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Die Passphrase muss mindestens 8 Zeichen lang sein.',
      );
    }
  }

  static String _formatUtc(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year.toString().padLeft(4, '0')}-${u.month.toString().padLeft(2, '0')}-'
        '${u.day.toString().padLeft(2, '0')}T${u.hour.toString().padLeft(2, '0')}:'
        '${u.minute.toString().padLeft(2, '0')}:${u.second.toString().padLeft(2, '0')}Z';
  }
}
