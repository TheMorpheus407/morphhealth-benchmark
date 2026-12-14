import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/helpers.dart';

/// Lokaler verschlüsselter Datenbestand ("morphhealth.db").
///
/// Aufbau (binär):
///   magic "MH01" (4 Bytes) | AES-GCM-Konkatenation (Nonce + Ciphertext + MAC)
///
/// Der 32-Byte-Schlüssel kommt aus der sicheren App-Speicherung bzw. aus einer
/// externen Schlüsseldatei (mh-CLI); er liegt nie im Datenverzeichnis.
class EncryptedFileStore {
  static const magic = 'MH01';

  final Directory dataDir;

  EncryptedFileStore(this.dataDir);

  File get _file => File('${dataDir.path}/morphhealth.db');

  Future<bool> exists() async => _file.exists();

  Future<Map<String, dynamic>?> read(List<int> key) async {
    if (!await _file.exists()) return null;
    final bytes = await _file.readAsBytes();
    if (bytes.length < 4) {
      throw const FormatException('Beschädigter Datenbestand (zu kurz).');
    }
    if (String.fromCharCodes(bytes.sublist(0, 4)) != magic) {
      throw const FormatException('Ungültige Dateiform im Datenbestand.');
    }
    final aes = AesGcm.with256bits();
    final secretKey = await SecretKey(key).extract();
    final box = SecretBox.fromConcatenation(
      bytes.sublist(4),
      nonceLength: aes.nonceLength,
      macLength: aes.macAlgorithm.macLength,
      copy: false,
    );
    final plaintext = await aes.decrypt(box, secretKey: secretKey).catchError((e) {
      throw const FormatException('Schlüsseldatei falsch, Daten beschädigt oder Datei manipuliert.');
    });
    final decoded = jsonDecode(utf8.decode(plaintext));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Datenbestand ist kein JSON-Objekt.');
    }
    return decoded;
  }

  Future<void> write(List<int> key, Map<String, dynamic> json) async {
    await dataDir.create(recursive: true);
    final plaintext = utf8.encode(jsonEncode(json));
    final aes = AesGcm.with256bits();
    final secretKey = await SecretKey(key).extract();
    final box = await aes.encrypt(plaintext, secretKey: secretKey);
    final out = <int>[
      ...magic.codeUnits,
      ...box.concatenation(),
    ];
    await _file.writeAsBytes(out, flush: true);
  }

  Future<void> delete() async {
    if (await _file.exists()) await _file.delete();
  }
}

/// Passwortgeschützte Sicherung.
///
/// Aufbau (binär):
///   magic "MHFB" (4 Bytes) | Salt (16 Bytes) |
///   AES-GCM-Konkatenation (Nonce + Ciphertext + MAC)
///
/// Schlüssel: Argon2id(Passphrase, Salt, 19 MiB, Parallelismus 1,
/// 2 Iterationen, 32 Byte Hash).
class BackupCrypto {
  static const magic = 'MHFB';
  static const saltLength = 16;

  static Future<List<int>> passphraseKey(String passphrase, List<int> salt) async {
    final argon = Argon2id(
      memory: 19456, // 19 MiB
      parallelism: 1,
      iterations: 2,
      hashLength: 32,
    );
    final secret = await argon.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );
    return secret.extractBytes();
  }

  static Future<List<int>> create({
    required String passphrase,
    required List<int> plaintext,
  }) async {
    final salt = randomBytes(saltLength);
    final key = await passphraseKey(passphrase, salt);
    final aes = AesGcm.with256bits();
    final box = await aes.encrypt(
      plaintext,
      secretKey: await SecretKey(key).extract(),
    );
    return <int>[
      ...magic.codeUnits,
      ...salt,
      ...box.concatenation(),
    ];
  }

  /// Entschlüsselt die Sicherung. Wirft FormatException bei falschem Passwort
  /// oder kaputtem Dateiformat.
  static Future<List<int>> restore({
    required String passphrase,
    required List<int> bytes,
  }) async {
    if (bytes.length < 4 + saltLength + 12 + 16) {
      throw const FormatException('Sicherung ist zu kurz oder beschädigt.');
    }
    if (String.fromCharCodes(bytes.sublist(0, 4)) != magic) {
      throw const FormatException('Ungültige Sicherungsdatei (Magic fehlt).');
    }
    final salt = bytes.sublist(4, 4 + saltLength);
    final rest = bytes.sublist(4 + saltLength);
    final aes = AesGcm.with256bits();
    final box = SecretBox.fromConcatenation(
      rest,
      nonceLength: aes.nonceLength,
      macLength: aes.macAlgorithm.macLength,
      copy: false,
    );
    final key = await passphraseKey(passphrase, salt);
    try {
      return await aes.decrypt(box, secretKey: await SecretKey(key).extract()).catchError((e) {
        throw const FormatException('Falsches Passwort oder beschädigte Sicherung.');
      });
    } on SecretBoxAuthenticationError {
      throw const FormatException('Falsches Passwort oder beschädigte Sicherung.');
    }
  }
}
