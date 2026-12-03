import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

final AesGcm _aes = AesGcm.with256bits();
final Pbkdf2 _pbkdf2 = Pbkdf2.hmacSha256(iterations: 210000, bits: 256);

List<int> randomBytes(int length) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256), growable: false);
}

Future<List<int>> derivePassphraseKey(String passphrase, List<int> salt) async {
  final key = await _pbkdf2.deriveKeyFromPassword(
    password: passphrase,
    nonce: salt,
  );
  return key.extractBytes();
}

class EncryptedBlob {
  static const int formatVersion = 1;
  final String keyMode;
  final int iterations;
  final List<int> salt;
  final List<int> nonce;
  final List<int> mac;
  final List<int> cipherText;

  const EncryptedBlob({
    required this.keyMode,
    required this.iterations,
    required this.salt,
    required this.nonce,
    required this.mac,
    required this.cipherText,
  });

  static Future<EncryptedBlob> sealRaw(
    List<int> plain,
    List<int> key,
  ) async {
    final box = await _aes.encrypt(plain, secretKey: SecretKey(key));
    return EncryptedBlob(
      keyMode: 'raw32',
      iterations: 0,
      salt: const <int>[],
      nonce: box.nonce,
      mac: box.mac.bytes,
      cipherText: box.cipherText,
    );
  }

  static Future<EncryptedBlob> sealPassphrase(
    List<int> plain,
    String passphrase, {
    List<int>? salt,
  }) async {
    final usedSalt = salt ?? randomBytes(16);
    final key = await derivePassphraseKey(passphrase, usedSalt);
    final box = await _aes.encrypt(plain, secretKey: SecretKey(key));
    return EncryptedBlob(
      keyMode: 'pbkdf2-hmac-sha256',
      iterations: 210000,
      salt: usedSalt,
      nonce: box.nonce,
      mac: box.mac.bytes,
      cipherText: box.cipherText,
    );
  }

  Future<List<int>> openRaw(List<int> key) => _aes.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
        secretKey: SecretKey(key),
      );

  Future<List<int>> openPassphrase(String passphrase) async {
    if (keyMode != 'pbkdf2-hmac-sha256') {
      throw const FormatException('Kein passphrase-geschützter Container.');
    }
    final key = await _pbkdf2.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    return _aes.decrypt(
      SecretBox(cipherText, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
  }

  Map<String, Object?> toJson() => {
        'format': 'morphhealth.encrypted',
        'version': formatVersion,
        'cipher': 'aes-256-gcm',
        'key_mode': keyMode,
        'iterations': iterations,
        'salt': base64.encode(salt),
        'nonce': base64.encode(nonce),
        'tag': base64.encode(mac),
        'ciphertext': base64.encode(cipherText),
      };

  factory EncryptedBlob.fromJson(Map<String, Object?> json) {
    if (json['format'] != 'morphhealth.encrypted') {
      throw const FormatException('Unbekanntes verschlüsseltes Format.');
    }
    return EncryptedBlob(
      keyMode: asString(json['key_mode'], 'raw32'),
      iterations: asInt(json['iterations'], 210000),
      salt: base64.decode(asString(json['salt'])),
      nonce: base64.decode(asString(json['nonce'])),
      mac: base64.decode(asString(json['tag'])),
      cipherText: base64.decode(asString(json['ciphertext'])),
    );
  }

  String encode() => jsonEncode(toJson());

  factory EncryptedBlob.decode(String source) =>
      EncryptedBlob.fromJson(jsonDecode(source) as Map<String, Object?>);
}

Uint8List utf8Bytes(String value) => Uint8List.fromList(utf8.encode(value));

String asString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

int asInt(Object? value, [int fallback = 0]) => switch (value) {
      num v => v.round(),
      String v => int.tryParse(v) ?? fallback,
      _ => fallback,
    };
