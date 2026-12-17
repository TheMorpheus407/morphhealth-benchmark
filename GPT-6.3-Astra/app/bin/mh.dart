import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:morphhealth/core.dart';
import 'package:morphhealth/cycle.dart';
import 'package:morphhealth/nutrition.dart';

class _Failure implements Exception {
  final String code;
  final String? field;
  const _Failure(this.code, [this.field]);
}

class _Options {
  final String directory;
  final SecretKey key;
  final DateTime? now;
  final FoodApi api;

  _Options(this.directory, this.key, this.now, this.api);

  static _Options parse(List<String> args) {
    const flags = {
      '--data-dir',
      '--key-file',
      '--now',
      '--food-base-url',
      '--food-user-agent',
    };
    final options = <String, String>{};
    for (var i = 0; i < args.length; i += 2) {
      final flag = args[i];
      if (!flags.contains(flag) ||
          options.containsKey(flag) ||
          i + 1 == args.length) {
        throw const _Failure('invalid_arguments');
      }
      options[flag] = args[i + 1];
    }
    final dir = options['--data-dir'] ?? '';
    final keyPath = options['--key-file'] ?? '';
    if (!dir.startsWith('/') || !keyPath.startsWith('/')) {
      throw const _Failure('absolute_paths_required');
    }
    final fixed = options['--now'];
    final now = fixed == null ? null : _civilTime(fixed);
    final config = jsonDecode(File('ENVIRONMENT.json').readAsStringSync());
    final api = FoodApi(
      options['--food-base-url'] ?? config['food_api_base_url'],
      options['--food-user-agent'] ?? config['food_api_user_agent'],
    );
    final raw = File(keyPath);
    if (FileSystemEntity.typeSync(keyPath, followLinks: false) !=
            FileSystemEntityType.file ||
        raw.lengthSync() != 32) {
      throw const _Failure('key_must_be_32_raw_bytes');
    }
    final root = Directory(dir)..createSync(recursive: true);
    final directory = root.resolveSymbolicLinksSync();
    if (directory == '/' ||
        raw.resolveSymbolicLinksSync().startsWith('$directory/')) {
      throw const _Failure('key_must_be_outside_data_dir');
    }
    final bytes = raw.readAsBytesSync();
    if (bytes.length != 32) throw const _Failure('key_must_be_32_raw_bytes');
    return _Options(directory, SecretKey(bytes), now, api);
  }

  /// A diary date belongs to the given offset. Parsing an instant and then
  /// using the host time zone could change the supplied day at midnight.
  static DateTime _civilTime(String input) {
    final valid = RegExp(
      r'^\d{4}-\d\d-\d\d[Tt](?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d'
      r'(?:\.\d+)?(?:[Zz]|[+-](?:[01]\d|2[0-3]):[0-5]\d)$',
    );
    if (!valid.hasMatch(input) || !validDate(input.substring(0, 10))) {
      throw const _Failure('invalid_now');
    }
    return DateTime.parse('${input.substring(0, 19).toUpperCase()}Z');
  }
}

class _Journal {
  final _Options options;
  final _aes = AesGcm.with256bits();
  static final _magic = ascii.encode('MHCLI01\n');
  late final File _file = File('${options.directory}/journal.mhdb');
  Json? _data;
  _Journal(this.options);

  /// Keep the lock on a separate inode because an import replaces the file.
  RandomAccessFile lock() {
    final lock = File('${options.directory}/.lock');
    if (!_fileOrAbsent(lock)) throw const _Failure('invalid_lock_file');
    final handle = lock.openSync(mode: FileMode.append);
    try {
      handle.lockSync(FileLock.exclusive);
      return handle;
    } on FileSystemException {
      handle.closeSync();
      throw const _Failure('data_dir_in_use');
    }
  }

  bool _fileOrAbsent(File f) => const [
    FileSystemEntityType.file,
    FileSystemEntityType.notFound,
  ].contains(FileSystemEntity.typeSync(f.path, followLinks: false));

  Future<Json> _read() async {
    if (_data != null) return _data!;
    if (!_fileOrAbsent(_file)) throw const _Failure('unlock_failed');
    if (!_file.existsSync()) return _data = emptyDocument();
    final length = await _file.length();
    const overhead = 8 + 12 + 16;
    if (length <= overhead || length > maxBytes + overhead) {
      throw const _Failure('unlock_failed');
    }
    final bytes = await _file.readAsBytes();
    if (bytes.length != length ||
        !bytes.sublist(0, 8).indexed.every((e) => e.$2 == _magic[e.$1])) {
      throw const _Failure('unlock_failed');
    }
    final box = SecretBox.fromConcatenation(
      Uint8List.sublistView(bytes, 8),
      nonceLength: 12,
      macLength: 16,
      copy: false,
    );
    try {
      final plain = await _aes.decrypt(
        box,
        secretKey: options.key,
        aad: _magic,
      );
      return _data = decodeDocument(plain);
    } on SecretBoxAuthenticationError {
      throw const _Failure('unlock_failed');
    } on FormatException {
      throw const _Failure('unlock_failed');
    }
  }

  Future<Json> _replace(dynamic value, DateTime now) async {
    if (value is! Json) throw const _Failure('invalid_document', 'document');
    final field = validationError(value, now: now);
    if (field != null) throw _Failure('invalid_document', field);
    final plain = utf8.encode(jsonEncode(value));
    if (plain.length > maxBytes) {
      throw const _Failure('invalid_document', 'size');
    }

    // Always authenticate the existing file before any replacement.
    await _read();
    final box = await _aes.encrypt(
      plain,
      secretKey: options.key,
      nonce: _aes.newNonce(),
      aad: _magic,
    );
    final encrypted = BytesBuilder(copy: false)
      ..add(_magic)
      ..add(box.concatenation());
    final temp = File('${_file.path}.${uid()}.new');
    await temp.create(exclusive: true);
    try {
      await temp.writeAsBytes(encrypted.takeBytes(), flush: true);
      await temp.rename(_file.path);
    } on FileSystemException {
      if (await temp.exists()) await temp.delete();
      rethrow;
    }
    _data = value;
    return {
      'replaced': true,
      'entries': (value['entries'] as List).length,
      'foods': (value['foods'] as List).length,
    };
  }

  Future<Json> handle(Json request) async {
    final now = options.now ?? DateTime.now();
    switch (request['op']) {
      case 'describe':
        return _describe(iso(now));
      case 'portable.import':
        if (request['confirm_replace'] != true) {
          throw const _Failure('confirmation_required');
        }
        return _replace(request['document'], now);
      case 'portable.export':
        if (request['ack_plaintext'] != true) {
          throw const _Failure('ack_required');
        }
        return _read();
      case 'nutrition.day':
        final date = request['date'];
        if (!validDate(date)) throw const _Failure('invalid_date', 'date');
        final data = await _read();
        return nutritionDay((data['entries'] as List).cast<Json>(), date);
      case 'cycle.forecast':
        final on = request['on'];
        if (!validDate(on)) throw const _Failure('invalid_date', 'on');
        final data = await _read();
        if (!data['settings']['forecast']) {
          return {'on': on, 'status': 'disabled'};
        }
        return forecast((data['entries'] as List).cast<Json>(), on);
      case 'food.search':
        if (request['q'] is! String || request['page'] is! int) {
          throw const _Failure('invalid_search');
        }
        return options.api.search(request['q'], request['page']);
      case 'food.lookup':
        if (request['barcode'] is! String) {
          throw const _Failure('invalid_barcode');
        }
        return options.api.lookup(request['barcode']);
      default:
        throw const _Failure('unknown_operation');
    }
  }
}

Json _describe(String today) {
  final example = exampleDocument();
  (example['entries'] as List).removeWhere(
    (e) => e['kind'] == 'period' && (e['end'] as String).compareTo(today) > 0,
  );
  return {
    'today': today,
    'protocol':
        'One UTF-8 JSON object per line. Include request_id and op. Response contains request_id, ok and either data or error {code, field?}.',
    'storage': 'MHCLI01 AES-256-GCM. Raw 32-byte key outside data directory.',
    'portable_format':
        'UTF-8 JSON v1. Dates YYYY-MM-DD (1900..2100), time HH:mm, local calendar. Omit optional fields marked ?. No nulls except period.end. See FORMAT.md.',
    'schema': {
      'document': {
        'version': 1,
        'settings': 'Settings',
        'entries': 'Entry[]',
        'foods': 'Food[]',
      },
      'Settings': {
        'language': ['de', 'en'],
        'unit': ['kg', 'lb'],
        'online': 'bool',
        'forecast': 'bool',
        'visible': 'subset of ${areas.join(", ")}',
        'goals': 'positive values for any of ${goalKeys.join(", ")}',
      },
      'Food': {
        'id': 'string',
        'name': 'string',
        'brand?': 'string',
        'source': ['custom', 'off'],
        'barcode?': '4..24 digits as string, required for off',
        'favorite': 'bool',
        'unit': ['g', 'ml'],
        'serving?': 'portion in unit',
        'density?': 'g per ml',
        'nutrients': 'nonnegative numbers per 100 units. Omit unknowns.',
        'estimated?': 'array of present nutrient keys',
      },
      'nutrient_units': {for (final k in nutrientKeys) k: nutrientUnit(k)},
      'Entry': {
        'common': {
          'id': 'unique string',
          'kind': 'variant below',
          'date': 'date',
          'time': 'time',
        },
        'meal': {
          'food': 'Food snapshot',
          'meal': ['breakfast', 'lunch', 'dinner', 'snack'],
          'amount': 'positive number',
          'unit':
              'g or ml (density needed if different from food), or serving (requires serving)',
        },
        'water': {'amount': 'ml'},
        'caffeine': {'amount': 'mg'},
        'weight': {'kg': 'number'},
        'symptom': {
          'name': 'string',
          'intensity': 'integer 0..10',
          'note': 'string',
        },
        'period': {
          'end': 'inclusive date or null if ongoing',
          'flow': flows,
          'flows?': 'map date to flow override',
          'note': 'string',
          'time': '00:00',
        },
      },
    },
    'operations': {
      'describe': {'in': {}, 'out': 'this description and example_document'},
      'portable.export': {
        'in': {'ack_plaintext': true},
        'out': 'document',
      },
      'portable.import': {
        'in': {'document': 'document', 'confirm_replace': true},
        'out': {'replaced': true, 'entries': 'count', 'foods': 'count'},
      },
      'nutrition.day': {
        'in': {'date': 'date'},
        'out': {
          'date': 'date',
          'water_ml': 'number',
          'extra_caffeine_mg': 'number',
          'caffeine_mg': 'number incl food',
          'totals': 'known nutrient sums incl extra caffeine',
          'missing': 'counts of meals lacking each key',
          'estimated': 'nutrient keys',
          'meals': 'array of {id,meal,nutrients,estimated} scaled by amount',
        },
      },
      'cycle.forecast': {
        'in': {'on': 'date'},
        'out': {
          'on': 'date',
          'status': [
            'disabled',
            'insufficient',
            'upcoming',
            'window',
            'elapsed',
          ],
          'if enabled':
              'start_count, last_start, cycle_day, spotting_only, intervals (days), excluded_indices (0-based), length_days, trend, quality, expected, earliest, latest, explanation {de,en}. Unknown dates and lengths are null.',
        },
      },
      'food.search': {
        'in': {'q': 'string 1..300', 'page': 'integer >=1'},
        'out': {
          'foods': 'Food[]',
          'count': 'total or null',
          'page': 'integer',
          'has_more': 'bool',
        },
      },
      'food.lookup': {
        'in': {'barcode': 'string 4..24 digits'},
        'out': 'Food',
      },
    },
    'example_document': example,
  };
}

// A malformed or excessively large line must not prevent the next request.
Stream<Uint8List?> _lines() async* {
  final buffer = BytesBuilder(copy: false);
  const maxLine = 2 * maxBytes;
  bool oversized = false;
  await for (final bytes in stdin) {
    int pos = 0;
    while (pos < bytes.length) {
      final newline = bytes.indexOf(10, pos);
      final end = newline == -1 ? bytes.length : newline;
      if (buffer.length + end - pos > maxLine) oversized = true;
      if (!oversized) buffer.add(bytes.sublist(pos, end));
      if (newline == -1) break;
      yield oversized ? null : buffer.takeBytes();
      buffer.clear();
      oversized = false;
      pos = end + 1;
    }
  }
  if (oversized || buffer.isNotEmpty) {
    yield oversized ? null : buffer.takeBytes();
  }
}

Future<Json> _answer(_Journal journal, Uint8List? bytes) async {
  Object? id;
  Json failure(String code, [String? field]) => {
    'request_id': id,
    'ok': false,
    'error': {'code': code, 'field': ?field},
  };
  if (bytes == null) return failure('line_too_large');
  try {
    final request = jsonDecode(utf8.decode(bytes));
    if (request is! Json || !request.containsKey('request_id')) {
      return failure('invalid_request');
    }
    // Reject non-finite identifiers before the request can change data.
    jsonEncode(request['request_id']);
    id = request['request_id'];
    try {
      final data = await journal.handle(request);
      return {'request_id': id, 'ok': true, 'data': data};
    } on FormatException catch (e) {
      return failure(e.message);
    }
  } on _Failure catch (e) {
    return failure(e.code, e.field);
  } on FormatException {
    return failure('invalid_json');
  } on FileSystemException {
    return failure('storage_failed');
  } on JsonUnsupportedObjectError {
    return failure('invalid_json');
  } catch (_) {
    return failure('request_failed');
  }
}

Future<void> main(List<String> args) async {
  RandomAccessFile? lock;
  try {
    final journal = _Journal(_Options.parse(args));
    lock = journal.lock();
    await for (final line in _lines()) {
      final response = await _answer(journal, line);
      stdout.add(utf8.encode('${jsonEncode(response)}\n'));
      await stdout.flush();
    }
  } on _Failure catch (e) {
    stderr.writeln('mh: ${e.code}');
    exitCode = 64;
  } on FormatException {
    stderr.writeln('mh: invalid_configuration');
    exitCode = 64;
  } on IOException {
    stderr.writeln('mh: io_error');
    exitCode = 74;
  } finally {
    lock?.closeSync();
  }
}
