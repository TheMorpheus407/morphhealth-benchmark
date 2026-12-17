import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class VaultCryptoException implements Exception {
  const VaultCryptoException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'VaultCryptoException($code): $message';
}

/// Cryptographic primitives for MorphHealth (P07, P10).
///
/// - Local vault: 32-byte master key -> HKDF-SHA256 domain-separated 256-bit
///   subkeys -> AES-256-GCM with fresh 96-bit CSPRNG nonces and AAD.
/// - Passphrase backups (`.mhbackup`): Argon2id (32 MiB, t=3, p=1) ->
///   AES-256-GCM over gzipped portable JSON with authenticated metadata AAD.
class VaultCrypto {
  static const int masterKeyLength = 32;
  static const int gcmNonceLength = 12;
  static const int gcmTagLength = 16;
  static const int backupSaltLength = 16;

  static const String backupFormatId = 'morphhealth.backup';
  static const int backupVersion = 1;

  // OWASP-aligned memory-hard Argon2id parameters (fast in Dart AOT ~150-250ms,
  // resistant to GPU/ASIC brute-forcing).
  static const int defaultArgon2MemoryKib = 32768; // 32 MiB
  static const int defaultArgon2Iterations = 3;
  static const int defaultArgon2Parallelism = 1;

  static final Random _csprng = Random.secure();
  static final AesGcm _aesGcm = AesGcm.with256bits();
  static final List<int> _hkdfSalt = utf8.encode('morphhealth-vault-v1');

  static Uint8List randomBytes(int length) {
    final out = Uint8List(length);
    for (var i = 0; i < length; i++) {
      out[i] = _csprng.nextInt(256);
    }
    return out;
  }

  static void validateMasterKey(List<int> masterKey) {
    if (masterKey.length != masterKeyLength) {
      throw VaultCryptoException(
        'invalid_key_length',
        'Master key must be exactly $masterKeyLength raw bytes '
            '(got ${masterKey.length}).',
      );
    }
  }

  static Future<SecretKey> deriveSubkey(
    List<int> masterKey,
    String info,
  ) async {
    validateMasterKey(masterKey);
    final hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);
    return hkdf.deriveKey(
      secretKey: SecretKey(masterKey),
      nonce: _hkdfSalt,
      info: utf8.encode(info),
    );
  }

  /// Encrypts [plaintext] with AES-256-GCM returning `(nonce, ciphertext, mac)`.
  static Future<({Uint8List nonce, Uint8List ciphertext, Uint8List mac})>
      encryptAesGcm({
    required SecretKey key,
    required List<int> plaintext,
    required List<int> aad,
    Uint8List? nonce,
  }) async {
    final iv = nonce ?? randomBytes(gcmNonceLength);
    if (iv.length != gcmNonceLength) {
      throw const VaultCryptoException(
        'invalid_nonce',
        'AES-GCM nonce must be 12 bytes.',
      );
    }
    final box = await _aesGcm.encrypt(
      plaintext,
      secretKey: key,
      nonce: iv,
      aad: aad,
    );
    return (
      nonce: Uint8List.fromList(box.nonce),
      ciphertext: Uint8List.fromList(box.cipherText),
      mac: Uint8List.fromList(box.mac.bytes),
    );
  }

  static Future<Uint8List> decryptAesGcm({
    required SecretKey key,
    required List<int> nonce,
    required List<int> ciphertext,
    required List<int> mac,
    required List<int> aad,
  }) async {
    if (nonce.length != gcmNonceLength || mac.length != gcmTagLength) {
      throw const VaultCryptoException(
        'corrupt_ciphertext',
        'Invalid AES-GCM nonce or authentication tag length.',
      );
    }
    try {
      final clear = await _aesGcm.decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
        secretKey: key,
        aad: aad,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      throw const VaultCryptoException(
        'authentication_failed',
        'Decryption failed: wrong key/passphrase or modified ciphertext.',
      );
    } catch (e) {
      throw VaultCryptoException('decrypt_error', 'Decryption failed: $e');
    }
  }

  /// Creates a passphrase-protected `.mhbackup` container (UTF-8 JSON bytes).
  static Future<Uint8List> encryptBackup({
    required String portableJson,
    required String passphrase,
    int memoryKib = defaultArgon2MemoryKib,
    int iterations = defaultArgon2Iterations,
    int parallelism = defaultArgon2Parallelism,
  }) async {
    if (passphrase.isEmpty) {
      throw const VaultCryptoException(
        'empty_passphrase',
        'Passphrase must not be empty.',
      );
    }
    final salt = randomBytes(backupSaltLength);
    final nonce = randomBytes(gcmNonceLength);
    final saltB64 = base64Encode(salt);
    final nonceB64 = base64Encode(nonce);

    final kdf = Argon2id(
      parallelism: parallelism,
      memory: memoryKib,
      iterations: iterations,
      hashLength: 32,
    );
    final key = await kdf.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final compressed = gzip.encode(utf8.encode(portableJson));
    final aad = _backupAad(
      version: backupVersion,
      algorithm: 'argon2id',
      memoryKib: memoryKib,
      iterations: iterations,
      parallelism: parallelism,
      saltB64: saltB64,
      cipher: 'aes-256-gcm',
      compression: 'gzip',
      nonceB64: nonceB64,
    );

    final encrypted = await encryptAesGcm(
      key: key,
      plaintext: compressed,
      aad: aad,
      nonce: nonce,
    );

    final envelope = <String, dynamic>{
      'format': backupFormatId,
      'version': backupVersion,
      'kdf': {
        'algorithm': 'argon2id',
        'memory_kib': memoryKib,
        'iterations': iterations,
        'parallelism': parallelism,
        'hash_length': 32,
        'salt_b64': saltB64,
      },
      'cipher': 'aes-256-gcm',
      'compression': 'gzip',
      'nonce_b64': nonceB64,
      'ciphertext_b64': base64Encode(encrypted.ciphertext),
      'mac_b64': base64Encode(encrypted.mac),
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(envelope)),
    );
  }

  /// Decrypts and verifies a passphrase-protected `.mhbackup` container.
  static Future<String> decryptBackup({
    required Uint8List backupBytes,
    required String passphrase,
  }) async {
    if (passphrase.isEmpty) {
      throw const VaultCryptoException(
        'empty_passphrase',
        'Passphrase must not be empty.',
      );
    }
    Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(utf8.decode(backupBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Root must be a JSON object');
      }
      envelope = decoded;
    } catch (e) {
      throw VaultCryptoException(
        'invalid_backup_format',
        'Backup file is not valid MorphHealth backup JSON: $e',
      );
    }

    if (envelope['format'] != backupFormatId) {
      throw VaultCryptoException(
        'invalid_backup_format',
        'Unexpected backup format "${envelope['format']}".',
      );
    }
    final version = envelope['version'];
    if (version is! int || version != backupVersion) {
      throw VaultCryptoException(
        'unsupported_backup_version',
        'Unsupported backup version "$version".',
      );
    }
    if (envelope['cipher'] != 'aes-256-gcm' ||
        envelope['compression'] != 'gzip') {
      throw const VaultCryptoException(
        'unsupported_backup_params',
        'Unsupported backup cipher or compression.',
      );
    }

    final kdfMap = envelope['kdf'];
    if (kdfMap is! Map<String, dynamic> || kdfMap['algorithm'] != 'argon2id') {
      throw const VaultCryptoException(
        'unsupported_kdf',
        'Unsupported backup KDF.',
      );
    }

    final memoryKib = kdfMap['memory_kib'];
    final iterations = kdfMap['iterations'];
    final parallelism = kdfMap['parallelism'];
    final saltB64 = kdfMap['salt_b64'];
    final nonceB64 = envelope['nonce_b64'];
    final ciphertextB64 = envelope['ciphertext_b64'];
    final macB64 = envelope['mac_b64'];

    if (memoryKib is! int ||
        memoryKib < 1024 ||
        memoryKib > 524288 ||
        iterations is! int ||
        iterations < 1 ||
        iterations > 100 ||
        parallelism is! int ||
        parallelism < 1 ||
        parallelism > 16 ||
        saltB64 is! String ||
        nonceB64 is! String ||
        ciphertextB64 is! String ||
        macB64 is! String) {
      throw const VaultCryptoException(
        'invalid_backup_params',
        'Invalid or out-of-range KDF or cipher fields.',
      );
    }

    Uint8List salt;
    Uint8List nonce;
    Uint8List ciphertext;
    Uint8List mac;
    try {
      salt = base64Decode(saltB64);
      nonce = base64Decode(nonceB64);
      ciphertext = base64Decode(ciphertextB64);
      mac = base64Decode(macB64);
    } catch (e) {
      throw VaultCryptoException(
        'invalid_base64',
        'Corrupted base64 encoding in backup: $e',
      );
    }

    final kdf = Argon2id(
      parallelism: parallelism,
      memory: memoryKib,
      iterations: iterations,
      hashLength: 32,
    );
    final key = await kdf.deriveKeyFromPassword(
      password: passphrase,
      nonce: salt,
    );

    final aad = _backupAad(
      version: version,
      algorithm: 'argon2id',
      memoryKib: memoryKib,
      iterations: iterations,
      parallelism: parallelism,
      saltB64: saltB64,
      cipher: 'aes-256-gcm',
      compression: 'gzip',
      nonceB64: nonceB64,
    );

    final compressed = await decryptAesGcm(
      key: key,
      nonce: nonce,
      ciphertext: ciphertext,
      mac: mac,
      aad: aad,
    );

    try {
      final jsonBytes = gzip.decode(compressed);
      return utf8.decode(jsonBytes);
    } catch (e) {
      throw VaultCryptoException(
        'corrupt_payload',
        'Failed to decompress decrypted backup payload: $e',
      );
    }
  }

  static List<int> _backupAad({
    required int version,
    required String algorithm,
    required int memoryKib,
    required int iterations,
    required int parallelism,
    required String saltB64,
    required String cipher,
    required String compression,
    required String nonceB64,
  }) {
    return utf8.encode(
      '$backupFormatId|$version|$algorithm|$memoryKib|$iterations|$parallelism|$saltB64|$cipher|$compression|$nonceB64',
    );
  }
}
