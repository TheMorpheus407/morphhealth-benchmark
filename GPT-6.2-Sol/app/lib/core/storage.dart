import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'domain.dart';

const storeFilename = 'morphhealth.store';
const _storeMagic = 'MHSTORE1';
const _backupMagic = 'MHBACK01';
const _saltLength = 16;
const _nonceLength = 24;
const _tagLength = 16;
const _keyLength = 32;

final _cipher = Xchacha20.poly1305Aead();
final _backupKdf = Argon2id(
  memory: 65536,
  iterations: 3,
  parallelism: 4,
  hashLength: _keyLength,
);

class StorageException implements Exception {
  const StorageException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

/// An authenticated, atomically replaced snapshot of the portable document.
class EncryptedStore {
  EncryptedStore(this.directory, List<int> key)
    : _key = Uint8List.fromList(key) {
    if (key.length != _keyLength || key.any((byte) => byte < 0 || byte > 255)) {
      throw ArgumentError('The storage key must contain exactly 32 raw bytes.');
    }
  }

  final Directory directory;
  final Uint8List _key;

  // Dart file locks are process-wide on Linux. Queue calls from the same
  // isolate as well so two instances cannot write the same store concurrently.
  static final _pendingWrites = <String, Future<void>>{};

  Future<Json> read() async {
    final file = File('${directory.path}/$storeFilename');
    if (!await file.exists()) return emptyDocument();
    final bytes = await file.readAsBytes();
    final key = _key;
    return Isolate.run(() => _readStore(bytes, key));
  }

  Future<void> write(Json document) async {
    final key = _key;
    final bytes = await Isolate.run(() => _encodeStore(document, key));
    await directory.create(recursive: true);
    final path = await directory.resolveSymbolicLinks();
    final previous = _pendingWrites[path] ?? Future<void>.value();
    final write = previous.then((_) => _replace(path, bytes));
    final tail = write.then<void>((_) {}, onError: (Object error) {});
    _pendingWrites[path] = tail;
    try {
      await write;
    } finally {
      if (identical(_pendingWrites[path], tail)) _pendingWrites.remove(path);
    }
  }

  Future<void> _replace(String path, Uint8List bytes) async {
    final lock = await File(
      '$path/.morphhealth.lock',
    ).open(mode: FileMode.append);
    try {
      await lock.lock(FileLock.blockingExclusive);
      final destination = File('$path/$storeFilename');
      if (await destination.exists()) {
        // An invalid or incorrect key must never replace an existing store.
        final existing = await destination.readAsBytes();
        final key = _key;
        await Isolate.run(() => _verifyStore(existing, key));
      }
      final staging = File('$path/.morphhealth.pending');
      try {
        await staging.writeAsBytes(bytes, flush: true);
        await staging.rename(destination.path);
      } finally {
        if (await staging.exists()) await staging.delete();
      }
    } finally {
      await lock.close();
    }
  }
}

Future<Uint8List> encryptBackup(Json document, String passphrase) =>
    Isolate.run(() => _encryptBackup(document, passphrase));

Future<Json> decryptBackup(List<int> bytes, String passphrase) =>
    Isolate.run(() => _decryptBackup(Uint8List.fromList(bytes), passphrase));

Future<Uint8List> _encodeStore(Json document, Uint8List keyBytes) async {
  final key = SecretKeyData(keyBytes, overwriteWhenDestroyed: true);
  try {
    return await _seal(document, utf8.encode(_storeMagic), key);
  } finally {
    key.destroy();
  }
}

Future<Json> _readStore(Uint8List bytes, Uint8List key) async =>
    _decode(await _openStore(bytes, key));

Future<void> _verifyStore(Uint8List bytes, Uint8List key) async {
  await _openStore(bytes, key);
}

Future<List<int>> _openStore(Uint8List bytes, Uint8List keyBytes) async {
  _checkHeader(bytes, _storeMagic, 0);
  final key = SecretKeyData(keyBytes, overwriteWhenDestroyed: true);
  try {
    return await _open(bytes, _storeMagic.length, key);
  } on SecretBoxAuthenticationError {
    throw const StorageException(
      'store_authentication_failed',
      'The local store could not be authenticated with this key.',
    );
  } finally {
    key.destroy();
  }
}

Future<Uint8List> _encryptBackup(Json document, String passphrase) async {
  final random = Random.secure();
  final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
  final key = await _deriveBackupKey(passphrase, salt);
  try {
    return await _seal(document, [...utf8.encode(_backupMagic), ...salt], key);
  } finally {
    key.destroy();
  }
}

Future<Json> _decryptBackup(Uint8List bytes, String passphrase) async {
  _checkHeader(bytes, _backupMagic, _saltLength);
  const headerLength = _backupMagic.length + _saltLength;
  final salt = Uint8List.sublistView(bytes, _backupMagic.length, headerLength);
  final key = await _deriveBackupKey(passphrase, salt);
  try {
    return _decode(await _open(bytes, headerLength, key));
  } on SecretBoxAuthenticationError {
    throw const StorageException(
      'backup_authentication_failed',
      'The passphrase is incorrect or the backup is damaged.',
    );
  } finally {
    key.destroy();
  }
}

Future<SecretKey> _deriveBackupKey(String passphrase, List<int> salt) async {
  if (passphrase.isEmpty) {
    throw const StorageException('empty_passphrase', 'Enter a passphrase.');
  }
  final password = SecretKeyData(
    utf8.encode(passphrase),
    overwriteWhenDestroyed: true,
  );
  try {
    return await _backupKdf.deriveKey(secretKey: password, nonce: salt);
  } finally {
    password.destroy();
  }
}

Future<Uint8List> _seal(Json document, List<int> header, SecretKey key) async {
  final plain = utf8.encode(jsonEncode(parseDocument(document)));
  final box = await _cipher.encrypt(plain, secretKey: key, aad: header);
  final bytes = BytesBuilder(copy: false)
    ..add(header)
    ..add(box.nonce)
    ..add(box.cipherText)
    ..add(box.mac.bytes);
  return bytes.takeBytes();
}

Future<List<int>> _open(Uint8List bytes, int headerLength, SecretKey key) {
  final nonceEnd = headerLength + _nonceLength;
  final tagStart = bytes.length - _tagLength;
  final box = SecretBox(
    Uint8List.sublistView(bytes, nonceEnd, tagStart),
    nonce: Uint8List.sublistView(bytes, headerLength, nonceEnd),
    mac: Mac(Uint8List.sublistView(bytes, tagStart)),
  );
  return _cipher.decrypt(
    box,
    secretKey: key,
    aad: Uint8List.sublistView(bytes, 0, headerLength),
  );
}

void _checkHeader(Uint8List bytes, String magic, int saltLength) {
  if (bytes.length <= magic.length + saltLength + _nonceLength + _tagLength ||
      ascii.decode(bytes.take(magic.length).toList(), allowInvalid: true) !=
          magic) {
    throw const StorageException(
      'invalid_envelope',
      'The encrypted file is incomplete or uses an unsupported format.',
    );
  }
}

Json _decode(List<int> plain) => parseDocument(jsonDecode(utf8.decode(plain)));
