/// Verschlüsselter, anhängender Datenspeicher.
///
/// ## Dateiformat
///
/// `<data-dir>/morphhealth.journal` ist eine JSON-Lines-Datei. Die erste Zeile
/// ist ein Klartext-Kopf mit Formatkennung, Versionsnummer, Speicherkennung,
/// Schlüsselprüfung und den Startwerten der Sequenz- und Hashkette. Jede
/// weitere Zeile ist eine Operation:
///
/// ```json
/// {"seq":12,"op":"put","id":"…","chain":"…","ct":"…"}
/// ```
///
/// - `op` ist `put` (Datensatz anlegen/ersetzen) oder `del` (löschen).
/// - `ct` ist Base64 von `nonce || AES-256-GCM-Chiffretext || Tag` über die
///   Nutzlast `{"k":"<Art>","v":{…}}`. Die Art des Datensatzes steht damit
///   ausschließlich im verschlüsselten Teil.
/// - Die Zusatzdaten (AAD) der Verschlüsselung lauten
///   `morphhealth.record.v1|<store_id>|<seq>|<id>|<op>`. Ein Datensatz kann
///   dadurch nicht in eine andere Zeile, einen anderen Speicher oder unter
///   einer anderen Operation verschoben werden.
/// - `chain` ist `SHA-256(previous_chain|seq|id|op|ct)` als Hexwert. Die
///   Kette macht Umordnen, Auslassen und Einfügen von Zeilen erkennbar.
///
/// ## Eigenschaften
///
/// - Jede Änderung wird angehängt und mit `flush()` (fsync) dauerhaft gemacht.
/// - Beim Öffnen wird die Datei vollständig entschlüsselt und im Speicher
///   indiziert; Abfragen laufen danach ohne Dateizugriffe.
/// - `compact()` schreibt alle lebenden Datensätze in eine neue Datei und
///   ersetzt die alte atomar (Schreiben in `.tmp`, dann `rename`).
/// - Eine unvollständige oder beschädigte letzte Zeile (Stromausfall beim
///   Anhängen) wird beim Öffnen erkannt, abgeschnitten und als Warnung
///   gemeldet.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../crypto/crypto.dart';
import '../model/record.dart';
import '../util/clock.dart';
import '../util/dates.dart';
import '../util/errors.dart';
import '../util/json.dart';
import '../util/notifier.dart';
import 'record_codec.dart';

class JournalStore extends ChangeNotifier {
  JournalStore._({
    required Directory directory,
    required Uint8List key,
    required CryptoService crypto,
    required Clock clock,
  })  : _directory = directory,
        _key = key,
        _crypto = crypto,
        _clock = clock;

  static const String journalFileName = 'morphhealth.journal';
  static const String tempFileName = 'morphhealth.journal.tmp';
  static const String formatName = 'morphhealth.journal';
  static const int formatVersion = 1;
  static const String recordAadPrefix = 'morphhealth.record.v1';
  static const String keyCheckAadPrefix = 'morphhealth.keycheck.v1';
  static const String keyCheckPlaintext = 'morphhealth-keycheck-v1';

  /// Verdichtet wird beim Öffnen, wenn die Datei mindestens so viele tote wie
  /// lebende Zeilen enthält und die Zahl der toten Zeilen diese Grenze
  /// übersteigt.
  static const int compactionDeadLineThreshold = 1000;

  final Directory _directory;
  final Uint8List _key;
  final CryptoService _crypto;
  final Clock _clock;

  final Map<String, Record> _records = <String, Record>{};
  final Map<RecordKind, Map<String, Record>> _byKind = <RecordKind, Map<String, Record>>{
    for (final kind in RecordKind.values) kind: <String, Record>{},
  };
  final Map<RecordKind, Map<String, List<String>>> _byDate =
      <RecordKind, Map<String, List<String>>>{
    for (final kind in kDateIndexedKinds) kind: <String, List<String>>{},
  };

  String _storeId = '';
  int _seq = 0;
  String _chain = '';
  int _lineCount = 0;
  Future<void> _queue = Future<void>.value();
  RandomAccessFile? _append;
  bool _closed = false;
  final List<String> _warnings = <String>[];

  /// Öffnet oder erzeugt den Speicher in [directory].
  ///
  /// [key] muss ein 32-Byte-Schlüssel sein. Passt er nicht zu einem
  /// vorhandenen Speicher, wird [MorphHealthException] mit dem Code
  /// `wrong_key` ausgelöst.
  static Future<JournalStore> open({
    required Directory directory,
    required Uint8List key,
    CryptoService? crypto,
    Clock clock = const SystemClock(),
  }) async {
    if (!CryptoService.isValidDataKey(key)) {
      throw MorphHealthException(
        ErrorCodes.wrongKey,
        'Der Datenschlüssel muss genau $kDataKeyLength Byte lang sein '
            '(erhalten: ${key.length}).',
      );
    }
    final store = JournalStore._(
      directory: directory,
      key: key,
      crypto: crypto ?? CryptoService(),
      clock: clock,
    );
    await store._open();
    return store;
  }

  // ---------------------------------------------------------------- Lesen

  /// Anzahl der lebenden Datensätze.
  int get recordCount => _records.length;

  /// Kennung des Speichers (zufällig, Teil der AAD).
  String get storeId => _storeId;

  /// Warnungen aus der Wiederherstellung beim Öffnen.
  List<String> get recoveryWarnings => List<String>.unmodifiable(_warnings);

  /// Anzahl der Datenzeilen in der Datei.
  int get lineCount => _lineCount;

  /// Anzahl der Datenzeilen, die keinen lebenden Datensatz mehr beschreiben.
  int get deadLines => _lineCount - _records.length;

  bool get isClosed => _closed;

  File get file => File(p.join(_directory.path, journalFileName));

  /// Datensatz mit [id] oder `null`.
  T? byId<T extends Record>(String id) {
    final record = _records[id];
    if (record == null) return null;
    if (record is! T) {
      throw MorphHealthException(
        ErrorCodes.storageError,
        'Datensatz $id hat einen unerwarteten Typ ${record.kind.key}.',
      );
    }
    return record;
  }

  bool contains(String id) => _records.containsKey(id);

  /// Alle Datensätze einer Art, stabil sortiert.
  List<T> ofKind<T extends Record>(RecordKind kind) {
    final result = _byKind[kind]!.values.whereType<T>().toList();
    result.sort(compareRecords);
    return result;
  }

  /// Alle Datensätze einer Art an einem Kalendertag, nach Uhrzeit sortiert.
  List<T> onDate<T extends Record>(RecordKind kind, LocalDate date) {
    final ids = _byDate[kind]?[date.toIso()];
    if (ids == null || ids.isEmpty) return <T>[];
    final result = <T>[];
    for (final id in ids) {
      final record = _records[id];
      if (record is T) result.add(record);
    }
    result.sort(compareRecords);
    return result;
  }

  /// Anzahl der Datensätze einer Art je Kalendertag (Schlüssel `YYYY-MM-DD`).
  Map<String, int> countsByDate(RecordKind kind) {
    final result = <String, int>{};
    final byDate = _byDate[kind];
    if (byDate == null) return result;
    for (final entry in byDate.entries) {
      if (entry.value.isNotEmpty) result[entry.key] = entry.value.length;
    }
    return result;
  }

  /// Alle Datensätze (für Export und Verdichtung), stabil sortiert.
  List<Record> allRecords() {
    final result = _records.values.toList();
    result.sort((a, b) {
      final byKind = a.kind.index.compareTo(b.kind.index);
      if (byKind != 0) return byKind;
      return compareRecords(a, b);
    });
    return result;
  }

  // ------------------------------------------------------------ Schreiben

  /// Legt [record] an oder ersetzt einen vorhandenen Datensatz gleicher Kennung.
  ///
  /// Alle Dateizugriffe laufen über eine Warteschlange; überlappende Aufrufe
  /// werden dadurch serialisiert.
  Future<void> put(Record record) async {
    _ensureOpen();
    await _synchronized(() async {
      final previous = _records[record.id];
      _applyPut(record);
      try {
        await _appendLine('put', record.id, record);
      } catch (error) {
        if (previous == null) {
          _applyDelete(record.id);
        } else {
          _applyPut(previous);
        }
        rethrow;
      }
      notifyListeners();
    });
  }

  /// Löscht den Datensatz mit [id]. Gibt `false` zurück, wenn es ihn nicht gab.
  Future<bool> delete(String id) async {
    _ensureOpen();
    return _synchronized(() async {
      final previous = _records[id];
      if (previous == null) return false;
      _applyDelete(id);
      try {
        await _appendLine('del', id, null);
      } catch (error) {
        _applyPut(previous);
        rethrow;
      }
      notifyListeners();
      return true;
    });
  }

  /// Ersetzt den gesamten Inhalt durch [records] und schreibt ihn atomar.
  ///
  /// Wird [newStoreId] gesetzt, erhält der Speicher eine neue Kennung; alte
  /// Datensätze lassen sich dann nicht mehr in den neuen Speicher übertragen.
  Future<void> replaceAll(
    Iterable<Record> records, {
    bool newStoreId = false,
  }) async {
    _ensureOpen();
    await _synchronized(() async {
      final next = <Record>[];
      final seen = <String>{};
      for (final record in records) {
        if (!seen.add(record.id)) {
          throw MorphHealthException(
            ErrorCodes.duplicate,
            'Doppelte Kennung im neuen Datenbestand: ${record.id}.',
          );
        }
        next.add(record);
      }
      await _rewrite(next, newStoreId: newStoreId);
      notifyListeners();
    });
  }

  /// Schreibt alle lebenden Datensätze in eine neue, verdichtete Datei.
  Future<void> compact() async {
    _ensureOpen();
    await _synchronized(() async {
      await _rewrite(allRecords());
      notifyListeners();
    });
  }

  /// Löscht den gesamten Inhalt und vergibt eine neue Speicherkennung.
  Future<void> wipe() async {
    _ensureOpen();
    await _synchronized(() async {
      await _rewrite(const <Record>[], newStoreId: true);
      notifyListeners();
    });
  }

  Future<void> close() async {
    if (_closed) return;
    await _synchronized(() async {
      _closed = true;
      await _closeAppend();
    });
    dispose();
  }

  /// Führt [action] nach allen zuvor eingereihten Dateizugriffen aus.
  ///
  /// Die Warteschlange darf nicht aus einer laufenden Aktion heraus erneut
  /// betreten werden (kein verschachteltes `_synchronized`).
  Future<T> _synchronized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    final previous = _queue;
    _queue = previous.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  // ------------------------------------------------------------- Intern

  Future<void> _open() async {
    try {
      if (!await _directory.exists()) {
        await _directory.create(recursive: true);
      }
      final journal = file;
      final temp = File(p.join(_directory.path, tempFileName));
      if (await temp.exists()) {
        // Eine abgebrochene Verdichtung: die alte Datei ist noch vollständig.
        await temp.delete();
        _warnings.add('Unvollständige Verdichtung wurde verworfen.');
      }
      if (!await journal.exists()) {
        await _createEmpty();
        return;
      }
      await _load(journal);
    } on MorphHealthException {
      rethrow;
    } on FileSystemException catch (error) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Der Datenspeicher konnte nicht geöffnet werden: ${error.message}',
      );
    }
  }

  Future<void> _createEmpty() async {
    _storeId = _randomHex(16);
    _seq = 0;
    _chain = _randomHex(32);
    _lineCount = 0;
    await _rewrite(const <Record>[]);
    await _openAppend();
  }

  Future<void> _load(File journal) async {
    final bytes = await journal.readAsBytes();
    if (bytes.isEmpty) {
      _warnings.add('Die Speicherdatei war leer; es wurde ein neuer Speicher angelegt.');
      await _createEmpty();
      return;
    }

    var offset = 0;
    var lineIndex = 0;
    var truncatedAt = -1;
    var lastLineTerminated = true;
    Map<String, Object?>? header;

    while (offset < bytes.length) {
      final newline = _indexOf(bytes, 0x0a, offset);
      final end = newline == -1 ? bytes.length : newline;
      final hasTerminator = newline != -1;
      final lineBytes = bytes.sublist(offset, end);
      final lineStart = offset;
      offset = end + (hasTerminator ? 1 : 0);
      lastLineTerminated = hasTerminator;

      if (lineIndex == 0) {
        try {
          header = requireJsonObject(
            jsonDecode(utf8.decode(lineBytes)),
            'Kopfzeile',
          );
        } catch (_) {
          throw MorphHealthException(
            ErrorCodes.storageError,
            'Die Kopfzeile des Datenspeichers ist unlesbar.',
          );
        }
        final format = readString(header['format']);
        final version = readInt(header['version']);
        if (format != formatName) {
          throw MorphHealthException(
            ErrorCodes.storageError,
            'Unbekanntes Speicherformat "$format".',
          );
        }
        if (version == null || version > formatVersion) {
          throw MorphHealthException(
            ErrorCodes.unsupportedVersion,
            'Der Datenspeicher verwendet Version $version; unterstützt wird '
                'maximal $formatVersion.',
          );
        }
        _storeId = readString(header['store_id']) ?? '';
        _seq = readInt(header['seq_base']) ?? 0;
        _chain = readString(header['chain_base']) ?? '';
        if (_storeId.isEmpty || _chain.isEmpty) {
          throw MorphHealthException(
            ErrorCodes.storageError,
            'Die Kopfzeile enthält keine Speicherkennung oder Kettenbasis.',
          );
        }
        final keyCheck = readMap(header['key_check']);
        final ok = await _verifyKeyCheck(keyCheck, _storeId);
        if (!ok) {
          throw MorphHealthException(
            ErrorCodes.wrongKey,
            'Der Datenschlüssel passt nicht zu diesem Datenspeicher.',
          );
        }
        lineIndex++;
        continue;
      }

      final parsed = await _parseDataLine(lineBytes, hasTerminator);
      if (parsed == null) {
        truncatedAt = lineStart;
        break;
      }
      lineIndex++;
    }

    if (truncatedAt >= 0) {
      _warnings.add(
        'Die Speicherdatei endete mit einer unvollständigen oder beschädigten '
        'Zeile; sie wurde an Byte $truncatedAt abgeschnitten.',
      );
      // Der gültige Anfang wird in eine neue Datei geschrieben und ersetzt die
      // alte atomar. (Ein direktes Kürzen würde die Datei beim Öffnen im
      // Schreibmodus sofort leeren.)
      final temp = File(p.join(_directory.path, tempFileName));
      await temp.writeAsBytes(bytes.sublist(0, truncatedAt), flush: true);
      await temp.rename(journal.path);
    }

    if (header == null) {
      throw MorphHealthException(
        ErrorCodes.storageError,
        'Die Speicherdatei enthält keine Kopfzeile.',
      );
    }

    await _openAppend();

    if (!lastLineTerminated && truncatedAt < 0) {
      // Die letzte Zeile war gültig, aber ohne Zeilenumbruch: ergänzen, damit
      // der nächste Anhang eine eigene Zeile bleibt.
      final handle = _append!;
      await handle.writeFrom(const <int>[0x0a]);
      await handle.flush();
    }

    final dead = deadLines;
    if (dead >= compactionDeadLineThreshold && dead >= _records.length) {
      await _rewrite(allRecords());
      _warnings.add(
        'Der Datenspeicher wurde beim Öffnen verdichtet '
        '($dead veraltete Zeilen).',
      );
    }
  }

  /// Parst eine Datenzeile. Gibt `null` zurück, wenn sie ungültig ist.
  Future<bool?> _parseDataLine(List<int> lineBytes, bool hasTerminator) async {
    if (!hasTerminator) {
      // Ohne abschließenden Zeilenumbruch ist die Zeile möglicherweise nur
      // teilweise geschrieben worden.
      _warnings.add('Die letzte Zeile war nicht abgeschlossen.');
    }
    Map<String, Object?> line;
    try {
      line = requireJsonObject(jsonDecode(utf8.decode(lineBytes)), 'Datenzeile');
    } catch (_) {
      return null;
    }
    final seq = readInt(line['seq']);
    final op = readString(line['op']);
    final id = readString(line['id']);
    final chain = readString(line['chain']);
    final ctText = readString(line['ct']);
    if (seq == null ||
        op == null ||
        id == null ||
        id.isEmpty ||
        chain == null ||
        ctText == null ||
        (op != 'put' && op != 'del')) {
      return null;
    }
    if (seq != _seq + 1) {
      return null;
    }
    final expectedChain = _computeChain(_chain, seq, id, op, ctText);
    if (expectedChain != chain) {
      return null;
    }
    final ct = CryptoService.fromBase64(ctText);
    if (ct == null) return null;
    final aad = '$recordAadPrefix|$_storeId|$seq|$id|$op';
    final clear = await _crypto.open(_key, ct, aad: aad);
    if (clear == null) return null;

    if (op == 'del') {
      _applyDelete(id);
    } else {
      try {
        final payload = requireJsonObject(
          jsonDecode(utf8.decode(clear)),
          'Nutzlast von $id',
        );
        final kindKey = readString(payload['k']);
        final kind = kindKey == null ? null : RecordKind.fromKey(kindKey);
        final value = readMap(payload['v']);
        if (kind == null || value == null) return null;
        final record = recordFromJson(kind, value);
        if (record.id != id) return null;
        _applyPut(record);
      } catch (_) {
        return null;
      }
    }

    _seq = seq;
    _chain = chain;
    _lineCount++;
    return true;
  }

  Future<void> _appendLine(String op, String id, Record? record) async {
    final handle = _append;
    if (handle == null) {
      throw MorphHealthException(
        ErrorCodes.storageError,
        'Der Datenspeicher ist nicht zum Schreiben geöffnet.',
      );
    }
    final seq = _seq + 1;
    final ct = await _sealRecordFor(_storeId, op, id, seq, record);
    final chain = _computeChain(_chain, seq, id, op, ct);
    final line = jsonEncode(<String, Object?>{
      'seq': seq,
      'op': op,
      'id': id,
      'chain': chain,
      'ct': ct,
    });
    try {
      await handle.writeFrom(utf8.encode('$line\n'));
      await handle.flush();
    } on FileSystemException catch (error) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Schreiben in den Datenspeicher fehlgeschlagen: ${error.message}',
      );
    }
    _seq = seq;
    _chain = chain;
    _lineCount++;
  }

  Future<void> _rewrite(
    List<Record> records, {
    bool newStoreId = false,
  }) async {
    await _closeAppend();
    final storeId = newStoreId ? _randomHex(16) : _storeId;
    final keyCheck = await _makeKeyCheck(storeId);
    final buffer = StringBuffer();
    buffer.writeln(jsonEncode(<String, Object?>{
      'format': formatName,
      'version': formatVersion,
      'store_id': storeId,
      'created': formatInstantUtc(_clock.nowUtc()),
      'cipher': 'aes-256-gcm',
      'key_check': keyCheck,
      'seq_base': _seq,
      'chain_base': _chain,
    }));

    final ordered = List<Record>.of(records)
      ..sort((a, b) {
        final byKind = a.kind.index.compareTo(b.kind.index);
        if (byKind != 0) return byKind;
        return compareRecords(a, b);
      });

    var seq = _seq;
    var chain = _chain;
    for (final record in ordered) {
      seq++;
      final ct = await _sealRecordFor(storeId, 'put', record.id, seq, record);
      chain = _computeChain(chain, seq, record.id, 'put', ct);
      buffer.writeln(jsonEncode(<String, Object?>{
        'seq': seq,
        'op': 'put',
        'id': record.id,
        'chain': chain,
        'ct': ct,
      }));
    }

    final temp = File(p.join(_directory.path, tempFileName));
    try {
      await temp.writeAsString(buffer.toString(), flush: true);
      await temp.rename(file.path);
    } on FileSystemException catch (error) {
      throw MorphHealthException(
        ErrorCodes.ioError,
        'Der Datenspeicher konnte nicht neu geschrieben werden: ${error.message}',
      );
    }

    _storeId = storeId;
    _seq = seq;
    _chain = chain;
    _lineCount = ordered.length;

    _records.clear();
    for (final kind in RecordKind.values) {
      _byKind[kind]!.clear();
    }
    for (final kind in kDateIndexedKinds) {
      _byDate[kind]!.clear();
    }
    for (final record in ordered) {
      _applyPut(record);
    }

    await _openAppend();
  }

  Future<String> _sealRecordFor(
    String storeId,
    String op,
    String id,
    int seq,
    Record? record,
  ) async {
    final aad = '$recordAadPrefix|$storeId|$seq|$id|$op';
    final payload = jsonEncode(<String, Object?>{
      'k': record?.kind.key ?? '_',
      'v': record?.toJson(),
    });
    final sealed = await _crypto.seal(_key, utf8.encode(payload), aad: aad);
    return base64.encode(sealed);
  }

  Future<Map<String, Object?>> _makeKeyCheck(String storeId) async {
    final sealed = await _crypto.seal(
      _key,
      utf8.encode('$keyCheckPlaintext|$storeId'),
      aad: '$keyCheckAadPrefix|$storeId',
    );
    return <String, Object?>{
      'algorithm': 'aes-256-gcm',
      'nonce': base64.encode(sealed.sublist(0, kNonceLength)),
      'ciphertext':
          base64.encode(sealed.sublist(kNonceLength, sealed.length - kMacLength)),
      'mac': base64.encode(sealed.sublist(sealed.length - kMacLength)),
      'aad': '$keyCheckAadPrefix|$storeId',
    };
  }

  Future<bool> _verifyKeyCheck(Map<String, Object?>? keyCheck, String storeId) async {
    if (keyCheck == null) return false;
    final nonce = CryptoService.fromBase64(readString(keyCheck['nonce']) ?? '');
    final body = CryptoService.fromBase64(readString(keyCheck['ciphertext']) ?? '');
    final mac = CryptoService.fromBase64(readString(keyCheck['mac']) ?? '');
    if (nonce == null || body == null || mac == null) return false;
    if (nonce.length != kNonceLength || mac.length != kMacLength) return false;
    final total = kNonceLength + body.length + kMacLength;
    final sealed = Uint8List(total)
      ..setRange(0, kNonceLength, nonce)
      ..setRange(kNonceLength, kNonceLength + body.length, body)
      ..setRange(kNonceLength + body.length, total, mac);
    final clear = await _crypto.open(
      _key,
      sealed,
      aad: '$keyCheckAadPrefix|$storeId',
    );
    if (clear == null) return false;
    try {
      return utf8.decode(clear) == '$keyCheckPlaintext|$storeId';
    } catch (_) {
      return false;
    }
  }

  void _applyPut(Record record) {
    final previous = _records[record.id];
    if (previous != null) {
      _unindex(previous);
    }
    _records[record.id] = record;
    _byKind[record.kind]![record.id] = record;
    final dateKey = dateKeyOf(record);
    if (dateKey != null) {
      final byDate = _byDate[record.kind]!;
      (byDate[dateKey] ??= <String>[]).add(record.id);
    }
  }

  void _applyDelete(String id) {
    final previous = _records.remove(id);
    if (previous == null) return;
    _unindex(previous);
  }

  void _unindex(Record record) {
    _byKind[record.kind]!.remove(record.id);
    final dateKey = dateKeyOf(record);
    if (dateKey != null) {
      final ids = _byDate[record.kind]?[dateKey];
      if (ids != null) {
        ids.remove(record.id);
        if (ids.isEmpty) {
          _byDate[record.kind]!.remove(dateKey);
        }
      }
    }
  }

  Future<void> _openAppend() async {
    await _closeAppend();
    _append = await file.open(mode: FileMode.append);
  }

  Future<void> _closeAppend() async {
    final handle = _append;
    _append = null;
    if (handle != null) {
      try {
        await handle.close();
      } on FileSystemException {
        // Schließen darf den Zustand nicht gefährden.
      }
    }
  }

  void _ensureOpen() {
    if (_closed) {
      throw MorphHealthException(
        ErrorCodes.storageError,
        'Der Datenspeicher ist geschlossen.',
      );
    }
  }

  static String _computeChain(String previous, int seq, String id, String op, String ct) {
    return CryptoService.sha256Hex(utf8.encode('$previous|$seq|$id|$op|$ct'));
  }

  static int _indexOf(List<int> bytes, int value, int from) {
    for (var i = from; i < bytes.length; i++) {
      if (bytes[i] == value) return i;
    }
    return -1;
  }

  static String _randomHex(int bytes) {
    final buffer = StringBuffer();
    for (final byte in _randomBytes(bytes)) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static List<int> _randomBytes(int length) {
    final random = Random.secure();
    return List<int>.generate(length, (_) => random.nextInt(256));
  }
}
