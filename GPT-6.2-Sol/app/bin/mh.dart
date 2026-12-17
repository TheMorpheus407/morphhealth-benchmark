import 'dart:convert';
import 'dart:io';

import 'package:morphhealth/core/domain.dart';
import 'package:morphhealth/core/food.dart';
import 'package:morphhealth/core/storage.dart';

const _usage =
    './mh --data-dir ABS --key-file ABS [--now RFC3339] '
    '[--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]';

typedef _ClockReading = ({String now, String today});

Future<void> main(List<String> arguments) async {
  if (arguments.length == 1 && arguments.single == '--help') {
    stderr.writeln(_usage);
    return;
  }
  final _Maintenance maintenance;
  try {
    maintenance = await _configure(arguments);
  } on FormatException catch (error) {
    stderr.writeln(error.message);
    stderr.writeln(_usage);
    exitCode = 64;
    return;
  } on FileSystemException catch (error) {
    stderr.writeln(error.message);
    exitCode = 74;
    return;
  }

  try {
    final lines = stdin
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());
    await for (final line in lines) {
      stdout.writeln(jsonEncode(await maintenance.handle(line)));
      await stdout.flush();
    }
  } finally {
    maintenance.food.close();
  }
}

Future<_Maintenance> _configure(List<String> arguments) async {
  const names = {
    '--data-dir',
    '--key-file',
    '--now',
    '--food-base-url',
    '--food-user-agent',
  };
  final options = <String, String>{};
  for (var i = 0; i < arguments.length; i += 2) {
    final option = arguments[i];
    if (!names.contains(option) ||
        i + 1 == arguments.length ||
        options.containsKey(option)) {
      throw const FormatException('Invalid or repeated command-line option.');
    }
    options[option] = arguments[i + 1];
  }
  final dataPath = options['--data-dir'];
  final keyPath = options['--key-file'];
  if (dataPath == null ||
      !dataPath.startsWith('/') ||
      keyPath == null ||
      !keyPath.startsWith('/')) {
    throw const FormatException(
      '--data-dir and --key-file require absolute paths.',
    );
  }

  final clock = _fixedClock(options['--now']);
  final keyFile = File(keyPath);
  if (await keyFile.length() != 32) {
    throw const FormatException('The key file must hold exactly 32 raw bytes.');
  }
  final directory = await Directory(dataPath).create(recursive: true);
  final realDirectory = await directory.resolveSymbolicLinks();
  final realKey = await keyFile.resolveSymbolicLinks();
  final directoryPrefix = realDirectory.endsWith('/')
      ? realDirectory
      : '$realDirectory/';
  if (realKey.startsWith(directoryPrefix)) {
    throw const FormatException('The key file must be outside --data-dir.');
  }
  final key = await keyFile.readAsBytes();
  if (key.length != 32) {
    throw const FormatException('The key file must hold exactly 32 raw bytes.');
  }

  final environment =
      jsonDecode(
            await File.fromUri(
              Platform.script.resolve('../../ENVIRONMENT.json'),
            ).readAsString(),
          )
          as Json;
  final food = FoodClient(
    baseUrl:
        options['--food-base-url'] ??
        environment['food_api_base_url'] as String,
    userAgent:
        options['--food-user-agent'] ??
        environment['food_api_user_agent'] as String,
  );
  return _Maintenance(EncryptedStore(directory, key), food, clock);
}

_ClockReading? _fixedClock(String? value) {
  if (value == null) return null;
  final match = RegExp(
    r'^(\d{4}-\d{2}-\d{2})[Tt](\d{2}):(\d{2}):(\d{2})(?:\.\d+)?(?:[Zz]|[+-](\d{2}):(\d{2}))$',
  ).firstMatch(value);
  if (match == null ||
      match.end != value.length ||
      int.parse(match[2]!) > 23 ||
      int.parse(match[3]!) > 59 ||
      int.parse(match[4]!) > 60 ||
      int.parse(match[5] ?? '0') > 23 ||
      int.parse(match[6] ?? '0') > 59) {
    throw const FormatException(
      '--now must be an RFC3339 timestamp with a timezone.',
    );
  }
  final day = match[1]!;
  parseDay(day);
  return (now: value, today: day);
}

_ClockReading _systemClock() {
  final now = DateTime.now();
  final offset = now.timeZoneOffset.inMinutes;
  final sign = offset < 0 ? '-' : '+';
  final hours = (offset.abs() ~/ 60).toString().padLeft(2, '0');
  final minutes = (offset.abs() % 60).toString().padLeft(2, '0');
  return (
    now: '${now.toIso8601String()}$sign$hours:$minutes',
    today: dayString(now),
  );
}

class _ProtocolError implements Exception {
  const _ProtocolError(this.code, this.message);

  final String code;
  final String message;
}

class _Maintenance {
  const _Maintenance(this.store, this.food, this.fixedClock);

  final EncryptedStore store;
  final FoodClient food;
  final _ClockReading? fixedClock;

  Future<Json> handle(String line) async {
    Object? requestId;
    try {
      final Object? decoded;
      try {
        decoded = jsonDecode(line);
      } on FormatException {
        throw const _ProtocolError('invalid_json', 'Expected one JSON object.');
      }
      if (decoded is! Json || !decoded.containsKey('request_id')) {
        throw const _ProtocolError(
          'invalid_request',
          'request_id is required.',
        );
      }
      requestId = decoded['request_id'];
      final data = await _dispatch(decoded);
      return {'request_id': requestId, 'ok': true, 'data': data};
    } on _ProtocolError catch (error) {
      return _failure(requestId, error.code, error.message);
    } on StorageException catch (error) {
      return _failure(requestId, error.code, error.message);
    } on FoodApiException catch (error) {
      return _failure(requestId, error.code, error.message);
    } on FormatException catch (error) {
      return _failure(requestId, 'invalid_value', error.message);
    } on FileSystemException {
      return _failure(
        requestId,
        'storage_io',
        'The local store is inaccessible.',
      );
    } catch (_) {
      return _failure(
        requestId,
        'internal_error',
        'The operation could not be completed.',
      );
    }
  }

  Future<Json> _dispatch(Json request) async {
    final op = _text(request, 'op');
    switch (op) {
      case 'describe':
        return _describe(fixedClock ?? _systemClock());
      case 'portable.export':
        _requireTrue(request, 'ack_plaintext');
        return store.read();
      case 'portable.import':
        _requireTrue(request, 'confirm_replace');
        final document = parseDocument(request['document']);
        await store.write(document);
        return {
          'replaced': true,
          'schemaVersion': document['schemaVersion'],
          'counts': {
            for (final kind in _collections)
              kind: (document[kind] as List).length,
          },
        };
      case 'nutrition.day':
        final date = _text(request, 'date');
        parseDay(date);
        return nutritionDay(await store.read(), date);
      case 'cycle.forecast':
        final on = _text(request, 'on');
        parseDay(on);
        return cycleForecast(
          await store.read(),
          on,
          today: (fixedClock ?? _systemClock()).today,
        );
      case 'food.search':
        final query = _text(request, 'q');
        final page = request['page'];
        if (page is! int || page < 1) {
          throw const _ProtocolError(
            'invalid_request',
            'page must be a positive integer.',
          );
        }
        return food.search(query, page, language: await _onlineLanguage());
      case 'food.lookup':
        final barcode = _text(request, 'barcode');
        return food.lookup(barcode, language: await _onlineLanguage());
      default:
        throw const _ProtocolError(
          'unknown_operation',
          'Unsupported operation.',
        );
    }
  }

  Future<String> _onlineLanguage() async {
    final document = await store.read();
    final settings = document['settings'] as Json;
    if (settings['onlineFood'] == false) {
      throw const _ProtocolError(
        'offline',
        'Online food requests are disabled.',
      );
    }
    return settings['language'] as String;
  }
}

Json _failure(Object? id, String code, String message) => {
  'request_id': id,
  'ok': false,
  'error': {'code': code, 'message': message},
};

String _text(Json request, String field) {
  final value = request[field];
  if (value is! String || value.trim().isEmpty) {
    throw _ProtocolError(
      'invalid_request',
      '$field must be a non-empty string.',
    );
  }
  return value;
}

void _requireTrue(Json request, String field) {
  if (request[field] != true) {
    throw _ProtocolError('confirmation_required', '$field must be true.');
  }
}

const _collections = [
  'foods',
  'entries',
  'drinks',
  'weights',
  'symptoms',
  'periods',
];

Json _describe(_ClockReading clock) => {
  'protocol': 'MH-PERSONAL-3',
  'transport': 'One UTF-8 JSON object per line, in request order.',
  'request': {'request_id': 'any JSON value', 'op': 'operation name'},
  'response': {
    'request_id': 'unchanged from request, null when unavailable',
    'ok': 'boolean',
    'data': 'present on success',
    'error': {'code': 'string', 'message': 'string'},
  },
  'clock': {'now': clock.now, 'today': clock.today},
  'operations': {
    'describe': {'input': {}, 'data': 'This object'},
    'portable.export': {
      'input': {'ack_plaintext': true},
      'data': 'PortableDocument',
    },
    'portable.import': {
      'input': {'confirm_replace': true, 'document': 'PortableDocument'},
      'data': {
        'replaced': true,
        'schemaVersion': 1,
        'counts': 'Collection lengths',
      },
    },
    'nutrition.day': {
      'input': {'date': 'YYYY-MM-DD'},
      'data': {
        'date': 'YYYY-MM-DD',
        'entries': 'Entry[] with computed nutrients per amount',
        'drinks': 'Drink[]',
        'totals': 'Nutrients, includes manually logged caffeine',
        'waterMl': 'number',
        'loggedCaffeineMg': 'number',
        'goals': 'Optional daily goal values by key',
      },
    },
    'cycle.forecast': {
      'input': {'on': 'YYYY-MM-DD'},
      'data': {
        'on': 'YYYY-MM-DD',
        'status': 'disabled | insufficient_history | estimate',
        'sampleCount': 'integer',
        'cycleDays': 'integer, when estimated',
        'variationDays': 'integer, when estimated',
        'lastStart': 'YYYY-MM-DD, when estimated',
        'start': 'YYYY-MM-DD, when estimated',
        'earliest': 'YYYY-MM-DD, when estimated',
        'latest': 'YYYY-MM-DD, when estimated',
        'overdue': 'boolean, when estimated',
      },
    },
    'food.search': {
      'input': {'q': 'string', 'page': 'integer greater than or equal to 1'},
      'data': {
        'query': 'string',
        'page': 'integer',
        'pageSize': 20,
        'count': 'integer',
        'hasMore': 'boolean',
        'products': 'Food[]',
      },
    },
    'food.lookup': {
      'input': {'barcode': 'string of digits, retain leading zeroes'},
      'data': {'barcode': 'string', 'product': 'Food or null'},
    },
  },
  'formats': {
    'portable':
        'UTF-8 JSON object. Format version 1 is used by Android and CLI.',
    'storage':
        'morphhealth.store, magic MHSTORE1, XChaCha20-Poly1305, 32-byte key.',
    'backup': 'Magic MHBACK01, Argon2id, XChaCha20-Poly1305. See SECURITY.md.',
  },
  'types': {
    'PortableDocument': {
      'schemaVersion': 1,
      'foods': 'Food[]',
      'entries': 'Entry[]',
      'drinks': 'Drink[]',
      'weights': 'Weight[]',
      'symptoms': 'Symptom[]',
      'periods': 'Period[]',
      'settings': 'Settings',
    },
    'Food': {
      'id': 'string',
      'name': 'string',
      'source': 'custom | off',
      'barcode?': 'string',
      'brand?': 'string',
      'basis': 'g | ml',
      'portionAmount?': 'positive number in basis unit',
      'density?': 'positive number in g/ml',
      'nutrients': 'Nutrients per 100 basis units',
    },
    'Nutrients':
        'Object with nutrient keys and non-negative numeric values. Omit unknown values.',
    'Entry': {
      'id': 'string',
      'food': 'Food snapshot',
      'date': 'YYYY-MM-DD',
      'time?': 'HH:MM',
      'meal': 'breakfast | lunch | dinner | snack',
      'amount': 'positive number',
      'unit': 'g | ml | portion',
    },
    'Drink': {
      'id': 'string',
      'kind': 'water | caffeine',
      'date': 'YYYY-MM-DD',
      'time?': 'HH:MM',
      'amount': 'positive number, water in ml and caffeine in mg',
    },
    'Weight': {'id': 'string', 'date': 'YYYY-MM-DD', 'kg': 'positive number'},
    'Symptom': {
      'id': 'string',
      'name': 'string',
      'date': 'YYYY-MM-DD',
      'time?': 'HH:MM',
      'intensity': 'integer 0 through 10',
      'note?': 'string',
    },
    'Period': {
      'id': 'string',
      'start': 'YYYY-MM-DD',
      'end': 'YYYY-MM-DD inclusive or null for ongoing',
      'flows': 'Map from YYYY-MM-DD to spotting | light | medium | heavy',
      'note?': 'string',
    },
    'Settings': {
      'language': 'de | en',
      'onlineFood': 'boolean',
      'weightUnit': 'kg | lb',
      'show': 'Boolean flags nutrition, cycle, weight and symptoms',
      'goals':
          'Optional numeric keys water (ml), kcal, protein, carbs, fat (g)',
      'favoriteFoodIds': 'string[]',
      'showForecast': 'boolean',
    },
  },
  'nutrients': {
    for (final nutrient in nutrients)
      nutrient.key: {
        'unit': nutrient.unit,
        'de': nutrient.de,
        'en': nutrient.en,
      },
  },
  'optionalFields':
      'A ? suffix in this description means the field can be omitted.',
  'validation': {
    'ids': 'Non-empty strings, unique within each collection.',
    'entryUnits':
        'Use the basis unit. A second g/ml unit needs density, and a portion needs portionAmount.',
    'settings': 'Omitted individual settings use the Android defaults.',
    'numbers': 'Document numeric values must be finite and at most 1e12.',
    'onlineFood':
        'The stored onlineFood and language settings apply to both food operations.',
  },
  'exampleDocument': exampleDocument(),
};
