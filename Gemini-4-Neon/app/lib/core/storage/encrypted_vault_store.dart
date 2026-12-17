import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;

import '../crypto/vault_crypto.dart';
import '../models/health_document.dart';

/// Encrypted local storage engine shared verbatim between the Android Flutter
/// application and the Linux `./mh` maintenance binary (P07, P10).
///
/// On-disk files inside `dataDir`:
/// - `vault.enc`: AES-256-GCM encrypted gzipped snapshot (`MHV1` binary framing)
/// - `wal.enc`:   AES-256-GCM encrypted append-only mutation frames (`MHW1`)
///
/// Zero plaintext health data ever touches disk.
class EncryptedVaultStore {
  EncryptedVaultStore._({
    required this.dataDir,
    required SecretKey snapshotKey,
    required SecretKey walKey,
  })  : _snapshotKey = snapshotKey,
        _walKey = walKey;

  static const List<int> snapshotMagic = [0x4D, 0x48, 0x56, 0x31]; // MHV1
  static const List<int> walMagic = [0x4D, 0x48, 0x57, 0x31]; // MHW1
  static const int snapshotHeaderBytes = 24;
  static const int walHeaderBytes = 28;
  static const int snapshotVersion = 1;
  static const int flagGzip = 0x0001;
  static const int autoCompactThreshold = 150;

  static const String snapshotFilename = 'vault.enc';
  static const String walFilename = 'wal.enc';

  final String dataDir;
  SecretKey _snapshotKey;
  SecretKey _walKey;
  int _walFrameCount = 0;

  File get _snapshotFile => File(p.join(dataDir, snapshotFilename));
  File get _walFile => File(p.join(dataDir, walFilename));

  static Future<EncryptedVaultStore> open({
    required String dataDir,
    required List<int> masterKey,
  }) async {
    VaultCrypto.validateMasterKey(masterKey);
    final dir = Directory(dataDir);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final snapshotKey =
        await VaultCrypto.deriveSubkey(masterKey, 'snapshot-aes-256-gcm');
    final walKey =
        await VaultCrypto.deriveSubkey(masterKey, 'wal-aes-256-gcm');
    return EncryptedVaultStore._(
      dataDir: dir.path,
      snapshotKey: snapshotKey,
      walKey: walKey,
    );
  }

  Future<void> rekey(List<int> newMasterKey) async {
    VaultCrypto.validateMasterKey(newMasterKey);
    _snapshotKey =
        await VaultCrypto.deriveSubkey(newMasterKey, 'snapshot-aes-256-gcm');
    _walKey = await VaultCrypto.deriveSubkey(newMasterKey, 'wal-aes-256-gcm');
  }

  int get walFrameCount => _walFrameCount;

  /// Loads the encrypted snapshot (if present) and all encrypted WAL mutation
  /// maps in sequence. Throws [VaultCryptoException] if the key is wrong or
  /// authenticated ciphertext was tampered with.
  Future<({HealthDocument? snapshot, List<Map<String, dynamic>> walMutations})>
      load() async {
    HealthDocument? snapshot;
    if (await _snapshotFile.exists()) {
      final raw = await _snapshotFile.readAsBytes();
      if (raw.isNotEmpty) {
        snapshot = await _readSnapshotBytes(raw);
      }
    }

    final mutations = <Map<String, dynamic>>[];
    if (await _walFile.exists()) {
      final rawWal = await _walFile.readAsBytes();
      if (rawWal.isNotEmpty) {
        final decoded = await _readWalBytes(rawWal);
        mutations.addAll(decoded);
      }
    }
    _walFrameCount = mutations.length;
    return (snapshot: snapshot, walMutations: mutations);
  }

  /// Atomically writes an encrypted compacted snapshot (`vault.enc`) and clears
  /// the WAL (`wal.enc`).
  Future<void> writeSnapshot(HealthDocument document) async {
    final jsonBytes = utf8.encode(jsonEncode(document.toJson()));
    final compressed = gzip.encode(jsonBytes);
    final nonce = VaultCrypto.randomBytes(VaultCrypto.gcmNonceLength);

    final header = ByteData(snapshotHeaderBytes);
    for (var i = 0; i < 4; i++) {
      header.setUint8(i, snapshotMagic[i]);
    }
    header.setUint16(4, snapshotVersion, Endian.big);
    header.setUint16(6, flagGzip, Endian.big);
    for (var i = 0; i < VaultCrypto.gcmNonceLength; i++) {
      header.setUint8(8 + i, nonce[i]);
    }
    header.setUint32(20, compressed.length, Endian.big);
    final headerBytes = header.buffer.asUint8List();

    final encrypted = await VaultCrypto.encryptAesGcm(
      key: _snapshotKey,
      plaintext: compressed,
      aad: headerBytes,
      nonce: nonce,
    );

    final output = BytesBuilder(copy: false)
      ..add(headerBytes)
      ..add(encrypted.ciphertext)
      ..add(encrypted.mac);

    final tmpFile = File(p.join(dataDir, '$snapshotFilename.tmp'));
    final raf = await tmpFile.open(mode: FileMode.write);
    try {
      await raf.writeFrom(output.toBytes());
      await raf.flush();
    } finally {
      await raf.close();
    }
    await tmpFile.rename(_snapshotFile.path);

    if (await _walFile.exists()) {
      await _walFile.delete();
    }
    _walFrameCount = 0;
  }

  /// Appends a single encrypted WAL frame for O(1) incremental durability.
  Future<void> appendWalMutation(Map<String, dynamic> mutation) async {
    final seq = _walFrameCount;
    final payload = utf8.encode(jsonEncode(mutation));
    final nonce = VaultCrypto.randomBytes(VaultCrypto.gcmNonceLength);

    final header = ByteData(walHeaderBytes);
    for (var i = 0; i < 4; i++) {
      header.setUint8(i, walMagic[i]);
    }
    header.setUint64(4, seq, Endian.big);
    for (var i = 0; i < VaultCrypto.gcmNonceLength; i++) {
      header.setUint8(12 + i, nonce[i]);
    }
    header.setUint32(24, payload.length, Endian.big);
    final headerBytes = header.buffer.asUint8List();

    final encrypted = await VaultCrypto.encryptAesGcm(
      key: _walKey,
      plaintext: payload,
      aad: headerBytes,
      nonce: nonce,
    );

    final frame = BytesBuilder(copy: false)
      ..add(headerBytes)
      ..add(encrypted.ciphertext)
      ..add(encrypted.mac);

    final raf = await _walFile.open(mode: FileMode.append);
    try {
      await raf.writeFrom(frame.toBytes());
      await raf.flush();
    } finally {
      await raf.close();
    }
    _walFrameCount += 1;
  }

  bool get shouldCompact => _walFrameCount >= autoCompactThreshold;

  /// Securely overwrites and deletes all encrypted vault files in [dataDir].
  Future<void> wipeFiles() async {
    final dir = Directory(dataDir);
    if (!await dir.exists()) return;
    final targets = [
      _snapshotFile,
      _walFile,
      File(p.join(dataDir, '$snapshotFilename.tmp')),
      File(p.join(dataDir, '$walFilename.tmp')),
    ];
    for (final file in targets) {
      if (await file.exists()) {
        try {
          final len = await file.length();
          if (len > 0) {
            final raf = await file.open(mode: FileMode.write);
            try {
              final chunk = Uint8List(len < 65536 ? len : 65536);
              var remaining = len;
              while (remaining > 0) {
                final writeLen =
                    remaining < chunk.length ? remaining : chunk.length;
                await raf.writeFrom(chunk, 0, writeLen);
                remaining -= writeLen;
              }
              await raf.flush();
            } finally {
              await raf.close();
            }
          }
        } catch (_) {
          // Best-effort zero-overwrite before delete.
        }
        await file.delete();
      }
    }
    _walFrameCount = 0;
  }

  Future<HealthDocument> _readSnapshotBytes(Uint8List raw) async {
    if (raw.length < snapshotHeaderBytes + VaultCrypto.gcmTagLength) {
      throw const VaultCryptoException(
        'corrupt_snapshot',
        'Snapshot file is truncated.',
      );
    }
    for (var i = 0; i < 4; i++) {
      if (raw[i] != snapshotMagic[i]) {
        throw const VaultCryptoException(
          'invalid_magic',
          'Snapshot file does not start with MHV1 magic header.',
        );
      }
    }
    final header = ByteData.sublistView(raw, 0, snapshotHeaderBytes);
    final version = header.getUint16(4, Endian.big);
    if (version != snapshotVersion) {
      throw VaultCryptoException(
        'unsupported_version',
        'Unsupported vault snapshot version $version.',
      );
    }
    final flags = header.getUint16(6, Endian.big);
    final nonce = Uint8List.sublistView(raw, 8, 20);
    final cipherLen = header.getUint32(20, Endian.big);
    final expectedTotal =
        snapshotHeaderBytes + cipherLen + VaultCrypto.gcmTagLength;
    if (raw.length != expectedTotal) {
      throw VaultCryptoException(
        'corrupt_snapshot_length',
        'Snapshot length mismatch (expected $expectedTotal, got ${raw.length}).',
      );
    }
    final aad = Uint8List.sublistView(raw, 0, snapshotHeaderBytes);
    final ciphertext = Uint8List.sublistView(
      raw,
      snapshotHeaderBytes,
      snapshotHeaderBytes + cipherLen,
    );
    final mac = Uint8List.sublistView(
      raw,
      snapshotHeaderBytes + cipherLen,
      expectedTotal,
    );

    final clearBytes = await VaultCrypto.decryptAesGcm(
      key: _snapshotKey,
      nonce: nonce,
      ciphertext: ciphertext,
      mac: mac,
      aad: aad,
    );

    final jsonBytes = (flags & flagGzip) != 0 ? gzip.decode(clearBytes) : clearBytes;
    final decoded = jsonDecode(utf8.decode(jsonBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const VaultCryptoException(
        'corrupt_snapshot_json',
        'Decrypted snapshot root is not a JSON object.',
      );
    }
    return HealthDocument.fromJson(decoded);
  }

  Future<List<Map<String, dynamic>>> _readWalBytes(Uint8List raw) async {
    final out = <Map<String, dynamic>>[];
    var offset = 0;
    var expectedSeq = 0;

    while (offset < raw.length) {
      if (raw.length - offset < walHeaderBytes + VaultCrypto.gcmTagLength) {
        // Incomplete tail frame from an interrupted append.
        break;
      }
      for (var i = 0; i < 4; i++) {
        if (raw[offset + i] != walMagic[i]) {
          throw const VaultCryptoException(
            'invalid_wal_magic',
            'Corrupted WAL frame header.',
          );
        }
      }
      final header = ByteData.sublistView(raw, offset, offset + walHeaderBytes);
      final seq = header.getUint64(4, Endian.big);
      if (seq != expectedSeq) {
        throw VaultCryptoException(
          'wal_sequence_mismatch',
          'WAL frame sequence mismatch (expected $expectedSeq, got $seq).',
        );
      }
      final nonce = Uint8List.sublistView(raw, offset + 12, offset + 24);
      final cipherLen = header.getUint32(24, Endian.big);
      final frameLen = walHeaderBytes + cipherLen + VaultCrypto.gcmTagLength;
      if (offset + frameLen > raw.length) {
        // Incomplete tail frame from an interrupted append.
        break;
      }
      final aad = Uint8List.sublistView(raw, offset, offset + walHeaderBytes);
      final ciphertext = Uint8List.sublistView(
        raw,
        offset + walHeaderBytes,
        offset + walHeaderBytes + cipherLen,
      );
      final mac = Uint8List.sublistView(
        raw,
        offset + walHeaderBytes + cipherLen,
        offset + frameLen,
      );

      final clear = await VaultCrypto.decryptAesGcm(
        key: _walKey,
        nonce: nonce,
        ciphertext: ciphertext,
        mac: mac,
        aad: aad,
      );

      final decoded = jsonDecode(utf8.decode(clear));
      if (decoded is! Map<String, dynamic>) {
        throw const VaultCryptoException(
          'corrupt_wal_entry',
          'Decrypted WAL mutation is not a JSON object.',
        );
      }
      out.add(decoded);
      offset += frameLen;
      expectedSeq += 1;
    }

    return out;
  }
}
