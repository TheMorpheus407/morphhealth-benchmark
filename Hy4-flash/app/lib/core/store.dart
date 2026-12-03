import 'dart:convert';
import 'dart:io';

import 'clock.dart';
import 'crypto.dart';
import 'model.dart';

/// Encrypted on-disk storage used by both the Android app and the CLI.
///
/// The health data file is always AES-256-GCM encrypted with a 32 byte key.
/// The key lives in a separate file outside [dataDir] (Android app: its own
/// app-private support directory). Neither file contains plaintext health data.
class DataStore {
  static const String dataFileName = 'healthdata.json.enc';
  final Directory dataDir;
  final File keyFile;

  late final List<int> _key;
  bool _loaded = false;

  DataStore({required this.dataDir, required this.keyFile});

  File get dataFile => File('${dataDir.path}${Platform.pathSeparator}$dataFileName');

  Future<void> initialize() async {
    if (_loaded) return;
    await dataDir.create(recursive: true);
    if (!await keyFile.exists()) {
      await keyFile.parent.create(recursive: true);
      await keyFile.writeAsBytes(randomBytes(32), flush: true);
    }
    final key = await keyFile.readAsBytes();
    if (key.length != 32) {
      throw const FormatException('Die Schlüsseldatei muss genau 32 rohe Bytes enthalten.');
    }
    _key = key;
    _loaded = true;
  }

  List<int> get key {
    if (!_loaded) throw StateError('DataStore.initialize() wurde nicht aufgerufen.');
    return _key;
  }

  Future<bool> exists() async => await initializeAsync() && await dataFile.exists();

  Future<bool> initializeAsync() async {
    await initialize();
    return true;
  }

  Future<HealthData> load() async {
    await initialize();
    if (!await dataFile.exists()) {
      final empty = HealthData.empty();
      await save(empty);
      return empty;
    }
    final source = await dataFile.readAsString();
    final blob = EncryptedBlob.decode(source);
    final plain = await blob.openRaw(_key);
    final json = jsonDecode(utf8.decode(plain)) as Map<String, Object?>;
    return HealthData.fromJson(json);
  }

  Future<void> save(HealthData data) async {
    await initialize();
    data.updatedAt = businessNow().toUtc().toIso8601String();
    final blob = await EncryptedBlob.sealRaw(utf8.encode(jsonEncode(data.toJson())), _key);
    final temporary = File('${dataFile.path}.tmp');
    await temporary.writeAsString(blob.encode(), flush: true);
    if (await dataFile.exists()) await dataFile.delete();
    await temporary.rename(dataFile.path);
  }

  Future<void> wipe() async {
    await initialize();
    if (await dataFile.exists()) await dataFile.delete();
  }
}

class BackupCodec {
  static Future<String> createBackup(HealthData data, String passphrase) async {
    final plain = utf8.encode(jsonEncode(data.toJson()));
    return (await EncryptedBlob.sealPassphrase(plain, passphrase)).encode();
  }

  static Future<HealthData> readBackup(String source, String passphrase) async {
    final blob = EncryptedBlob.decode(source);
    final plain = await blob.openPassphrase(passphrase);
    return HealthData.fromJson(jsonDecode(utf8.decode(plain)) as Map<String, Object?>);
  }
}
