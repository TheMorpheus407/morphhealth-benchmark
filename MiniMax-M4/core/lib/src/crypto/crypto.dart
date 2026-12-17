/// Kryptografische Grundfunktionen.
///
/// - Datensätze und Sicherungen werden mit AES-256-GCM authentifiziert
///   verschlüsselt.
/// - Passphrasen werden mit PBKDF2-HMAC-SHA256 zu Schlüsseln abgeleitet.
/// - Alle Zufallswerte stammen aus `Random.secure`.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

import '../util/errors.dart';
import '../util/ids.dart';

/// Länge des Datenschlüssels (AES-256).
const int kDataKeyLength = 32;

/// Länge der AES-GCM-Nonce in Bytes.
const int kNonceLength = 12;

/// Länge des AES-GCM-Authentisierungstags in Bytes.
const int kMacLength = 16;

/// Standard-Iterationen für die Passphrasenableitung.
///
/// Der Wert orientiert sich an der OWASP-Empfehlung für PBKDF2-HMAC-SHA256
/// (600 000). Die tatsächliche Laufzeit ist in README.md dokumentiert.
const int kDefaultPbkdf2Iterations = 600000;

class CryptoService {
  CryptoService({Cipher? cipher}) : _cipher = cipher ?? AesGcm.with256bits();

  final Cipher _cipher;

  /// Erzeugt einen neuen zufälligen Datenschlüssel.
  Uint8List newDataKey() => Uint8List.fromList(randomBytes(kDataKeyLength));

  /// Prüft, ob [key] ein gültiger 32-Byte-Schlüssel ist.
  static bool isValidDataKey(List<int> key) => key.length == kDataKeyLength;

  /// Verschlüsselt [plaintext] und gibt `nonce || ciphertext || tag` zurück.
  Future<Uint8List> seal(
    Uint8List key,
    List<int> plaintext, {
    required String aad,
  }) async {
    final nonce = randomBytes(kNonceLength);
    final box = await _cipher.encrypt(
      plaintext,
      secretKey: SecretKey(key),
      nonce: nonce,
      aad: utf8.encode(aad),
    );
    final result = Uint8List(kNonceLength + box.cipherText.length + kMacLength);
    result.setRange(0, kNonceLength, nonce);
    result.setRange(kNonceLength, kNonceLength + box.cipherText.length, box.cipherText);
    result.setRange(
      kNonceLength + box.cipherText.length,
      result.length,
      box.mac.bytes,
    );
    return result;
  }

  /// Entschlüsselt ein mit [seal] erzeugtes Paket.
  ///
  /// Gibt `null` zurück, wenn die Authentisierung fehlschlägt (falscher
  /// Schlüssel, veränderte Daten oder falsche Zusatzdaten).
  Future<Uint8List?> open(
    Uint8List key,
    List<int> sealed, {
    required String aad,
  }) async {
    if (sealed.length < kNonceLength + kMacLength) return null;
    final nonce = sealed.sublist(0, kNonceLength);
    final cipherText = sealed.sublist(kNonceLength, sealed.length - kMacLength);
    final mac = sealed.sublist(sealed.length - kMacLength);
    try {
      final clear = await _cipher.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: SecretKey(key),
        aad: utf8.encode(aad),
      );
      return Uint8List.fromList(clear);
    } catch (_) {
      return null;
    }
  }

  /// Leitet einen Schlüssel aus einer Passphrase ab (PBKDF2-HMAC-SHA256).
  Uint8List deriveKey({
    required List<int> passphrase,
    required List<int> salt,
    required int iterations,
    int length = kDataKeyLength,
  }) {
    if (iterations < 1000) {
      throw MorphHealthException(
        ErrorCodes.cryptoError,
        'Zu wenige PBKDF2-Iterationen: $iterations.',
      );
    }
    if (salt.length < 16) {
      throw MorphHealthException(
        ErrorCodes.cryptoError,
        'Das Salz muss mindestens 16 Byte lang sein.',
      );
    }
    return _pbkdf2Sha256(
      password: passphrase,
      salt: salt,
      iterations: iterations,
      length: length,
    );
  }

  /// SHA-256 als Hexadezimalzeichenkette.
  static String sha256Hex(List<int> data) => crypto.sha256.convert(data).toString();

  /// SHA-256 als Bytes.
  static Uint8List sha256Bytes(List<int> data) =>
      Uint8List.fromList(crypto.sha256.convert(data).bytes);

  /// Base64-Kodierung ohne Zeilenumbrüche.
  static String toBase64(List<int> bytes) => base64.encode(bytes);

  /// Base64-Dekodierung; gibt `null` bei ungültiger Eingabe zurück.
  static Uint8List? fromBase64(String value) {
    try {
      return base64.decode(value);
    } catch (_) {
      return null;
    }
  }
}

/// PBKDF2-HMAC-SHA256 (RFC 8018, Abschnitt 5.2).
Uint8List _pbkdf2Sha256({
  required List<int> password,
  required List<int> salt,
  required int iterations,
  required int length,
}) {
  final hmac = crypto.Hmac(crypto.sha256, password);
  const digestLength = 32;
  final blockCount = (length + digestLength - 1) ~/ digestLength;
  final output = Uint8List(blockCount * digestLength);
  final block = Uint8List(digestLength);
  final input = Uint8List(salt.length + 4)..setRange(0, salt.length, salt);

  for (var i = 1; i <= blockCount; i++) {
    input[salt.length] = (i >> 24) & 0xff;
    input[salt.length + 1] = (i >> 16) & 0xff;
    input[salt.length + 2] = (i >> 8) & 0xff;
    input[salt.length + 3] = i & 0xff;

    final first = hmac.convert(input).bytes;
    for (var k = 0; k < digestLength; k++) {
      block[k] = first[k];
    }
    for (var j = 1; j < iterations; j++) {
      final next = hmac.convert(block).bytes;
      for (var k = 0; k < digestLength; k++) {
        block[k] ^= next[k];
      }
    }
    output.setRange((i - 1) * digestLength, i * digestLength, block);
  }
  return Uint8List.sublistView(output, 0, length);
}
