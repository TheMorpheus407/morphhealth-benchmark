import 'dart:convert';
import 'dart:io';

import 'package:morphhealth/core/clock.dart';
import 'package:morphhealth/core/cycle.dart';
import 'package:morphhealth/core/food_api.dart';
import 'package:morphhealth/core/model.dart';
import 'package:morphhealth/core/nutrients.dart';
import 'package:morphhealth/core/repository.dart';
import 'package:morphhealth/core/store.dart';

const String _exampleDocument = '''
{
  "format": "morphhealth.portable",
  "version": 1,
  "settings": {
    "locale": "de",
    "weight_unit": "kg",
    "visible_sections": ["nutrition", "cycle", "weight", "symptoms"],
    "goals": {"water_ml": 2000, "kcal": 2000, "protein_g": 50, "carbs_g": 250, "fat_g": 70}
  },
  "foods": [{
    "id": "food_example",
    "name": "Beispiel-Banane",
    "brand": "Demo",
    "barcode": "",
    "source": "custom",
    "serving_label": "1 Stück",
    "serving_grams": 120,
    "per_100g": {"kcal": 89, "protein_g": 1.1, "carbs_g": 23, "fat_g": 0.3,
                 "fiber_g": 2.6, "potassium_mg": 358, "vitamin_c_mg": 8.7}
  }],
  "consumptions": [{
    "id": "con_example", "food_id": "food_example", "amount": 1,
    "unit": "serving", "meal": "breakfast", "at": "2026-09-23T08:30:00+02:00"
  }],
  "water": [{"id": "water_example", "amount_ml": 250, "at": "2026-09-23T09:00:00+02:00"}],
  "caffeine": [{"id": "caffeine_example", "amount_mg": 80, "at": "2026-09-23T09:00:00+02:00", "note": "Kaffee"}],
  "periods": [
    {"id": "per_1", "start": "2026-07-18", "end": "2026-07-22", "flow": "medium", "note": ""},
    {"id": "per_2", "start": "2026-08-15", "end": "2026-08-19", "flow": "light", "note": ""},
    {"id": "per_3", "start": "2026-09-12", "end": null, "flow": "medium", "note": "laufend"}
  ],
  "weights": [{"id": "weight_example", "date": "2026-09-23", "kg": 72.4, "note": ""}],
  "symptoms": [{"id": "sym_example", "name": "Kopfschmerz", "intensity": 4,
                "at": "2026-09-23T11:00:00+02:00", "note": "mild"}]
}
''';

Map<String, Object?> describe() => <String, Object?>{
      'product': 'MorphHealth',
      'protocol': 'MH-PERSONAL-3',
      'access': 'local JSON-lines maintenance access to the productive app functions',
      'usage': './mh --data-dir ABS --key-file ABS [--now RFC3339] '
          '[--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]',
      'data_files': {
        'data_dir': 'Persistent working data set. Contains healthdata.json.enc.',
        'healthdata.json.enc':
            'AES-256-GCM container (JSON with base64 nonce/tag/ciphertext).',
        'key_file':
            'Exactly 32 raw bytes, outside data_dir. Created automatically '
            'with cryptographically secure randomness if missing. Keep it '
            'safe: without it the data cannot be decrypted.',
        'on_first_start': 'Empty health data set is created and encrypted.',
      },
      'encryption': {
        'local_data': 'AES-256-GCM, 32 byte key from key_file, random 12 byte nonce',
        'backup': 'AES-256-GCM with PBKDF2-HMAC-SHA256 (210000 iterations, '
            '16 byte random salt) key from the user passphrase',
        'tls': 'HTTPS is always verified, never disabled.',
      },
      'document_format': {
        'format': 'morphhealth.portable',
        'version': 1,
        'encoding': 'UTF-8 JSON object',
        'all_fields':
            'Arrays may be empty. Missing optional fields use the defaults '
            'shown below. Unknown nutrient keys are preserved.',
        'settings': {
          'locale': '"de" (default) or "en"',
          'weight_unit': '"kg" (default) or "lb"',
          'visible_sections':
              'subset of ["nutrition","cycle","weight","symptoms"]',
          'goals':
              'object with water_ml, kcal, protein_g, carbs_g, fat_g (numbers)',
        },
        'foods': {
          'id': 'string, unique',
          'name': 'string',
          'brand': 'string, optional',
          'barcode': 'string, optional',
          'source': '"custom" or "off", optional',
          'serving_label': 'string, optional',
          'serving_grams': 'number, grams per serving, optional (default 100)',
          'per_100g': 'object mapping nutrient keys to amounts per 100 g / 100 ml',
        },
        'consumptions': {
          'id': 'string, unique',
          'food_id': 'string referencing foods[].id',
          'amount': 'number',
          'unit': '"g" | "ml" | "serving"',
          'meal': '"breakfast" | "lunch" | "dinner" | "snack"',
          'at': 'RFC3339 timestamp; its YYYY-MM-DD prefix defines the calendar day',
        },
        'water': {
          'id': 'string',
          'amount_ml': 'number',
          'at': 'RFC3339 timestamp',
        },
        'caffeine': {
          'id': 'string',
          'amount_mg': 'number',
          'at': 'RFC3339 timestamp',
          'note': 'string, optional',
        },
        'periods': {
          'id': 'string',
          'start': 'YYYY-MM-DD',
          'end': 'YYYY-MM-DD or null for an ongoing period',
          'flow': '"spotting" | "light" | "medium" | "heavy"',
          'note': 'string, optional',
        },
        'weights': {
          'id': 'string',
          'date': 'YYYY-MM-DD',
          'kg': 'number (kilograms, always stored in kg)',
          'note': 'string, optional',
        },
        'symptoms': {
          'id': 'string',
          'name': 'string, freely chosen',
          'intensity': 'integer 0..10',
          'at': 'RFC3339 timestamp',
          'note': 'string, optional',
        },
      },
      'nutrients': {
        'note': 'All amounts are per 100 g food. grams→millilitres is treated '
            'as 1:1 for drinks. 1 serving = serving_grams / 100.',
        'keys': [
          for (final def in nutrients)
            {'key': def.key, 'unit': def.unit, 'de': def.de, 'en': def.en},
        ],
      },
      'enums': {
        'unit': ['g', 'ml', 'serving'],
        'meal': ['breakfast', 'lunch', 'dinner', 'snack'],
        'flow': ['spotting', 'light', 'medium', 'heavy'],
        'phase': [
          'unknown', 'period', 'expected_period', 'premenstrual', 'regular'
        ],
        'confidence': ['none', 'low', 'medium', 'high'],
      },
      'example_document': jsonDecode(_exampleDocument),
      'operations': {
        'describe': {
          'input': '{}',
          'output': 'this description, including example_document',
        },
        'portable.export': {
          'input': '{"ack_plaintext": true}',
          'output': 'the complete portable document as data',
          'note': 'Requires explicit acknowledgement because the export is plaintext.',
        },
        'portable.import': {
          'input': '{"document": <portable document>, "confirm_replace": true}',
          'output': '{"ok": true, "replaced": true, "counts": {...}, "entry_count": n}',
          'note': 'Replaces the whole working data set.',
        },
        'nutrition.day': {
          'input': '{"date": "YYYY-MM-DD"}',
          'output': {
            'date': 'YYYY-MM-DD',
            'totals': 'nutrient key -> amount in the unit from nutrients',
            'water_ml': 'number',
            'caffeine_mg': 'number (drinks plus food caffeine)',
            'goals': 'number per goal key',
            'goal_progress': 'number per goal key (1.0 = 100%)',
            'meals': 'meal key -> {totals, entries}',
            'entries': 'list of {id, food_id, name, brand, amount, unit, meal, at, nutrients}',
            'entry_count': 'integer',
          },
        },
        'cycle.forecast': {
          'input': '{"on": "YYYY-MM-DD"}',
          'output': {
            'on': 'YYYY-MM-DD',
            'recorded_periods': 'integer',
            'recorded_cycles': 'integer (usable gaps between starts, 15..60 days)',
            'average_cycle_days': 'number',
            'average_period_days': 'number',
            'variability_days': 'number (standard deviation of cycle lengths)',
            'last_start': 'YYYY-MM-DD or null',
            'predicted_start': 'YYYY-MM-DD or null',
            'window_start': 'YYYY-MM-DD or null',
            'window_end': 'YYYY-MM-DD or null',
            'day_of_cycle': 'integer or null',
            'days_until_next': 'integer (negative = overdue) or null',
            'phase': 'see enums.phase',
            'confidence': 'see enums.confidence',
            'explanation_de': 'German explanation of the personal estimate',
            'explanation_en': 'English explanation of the personal estimate',
            'method': '"personal_history_average"',
            'disclaimer': 'string',
          },
        },
        'food.search': {
          'input': '{"q": "search text", "page": 1}',
          'output': {
            'query': 'string',
            'page': 'integer',
            'count': 'integer',
            'page_count': 'integer',
            'page_size': '20',
            'products': 'list of {barcode,name,brand,quantity,serving_label,'
                'serving_grams,image_url,nutriscore,per_100g}',
          },
          'contract': 'GET {base}/cgi/search.pl?search_terms={q}&search_simple=1'
              '&action=process&json=1&page={p}&page_size=20',
          'note': 'Read-only online lookup. The local diary works without it.',
        },
        'food.lookup': {
          'input': '{"barcode": "digits"}',
          'output': '{"found": true, "barcode": "...", "status": 1, "product": {...}} '
              'or {"found": false, "barcode": "...", "status": n}',
          'contract': 'GET {base}/api/v3.6/product/{barcode}.json',
        },
      },
      'request': {
        'line': 'one JSON object per line with request_id and op',
        'response': 'one JSON object per line with request_id, ok and data|error',
        'flush': 'after every answer',
        'eof': 'terminates the process',
      },
      'example_request': {'request_id': '1', 'op': 'describe'},
      'notes': [
        'This access uses the same repository and business functions as the '
        'Flutter application; it is not an independent implementation.',
        'Date buckets use the first ten characters of the RFC3339 timestamp.',
        'There is no diagnosis, ovulation or contraception calculation.',
      ],
    };

class CliException implements Exception {
  final String message;
  const CliException(this.message);
  @override
  String toString() => message;
}

Future<void> main(List<String> arguments) async {
  String? dataDir;
  String? keyFile;
  String? now;
  String? foodBaseUrl;
  String? foodUserAgent;

  for (var i = 0; i < arguments.length; i++) {
    final arg = arguments[i];
    String takeValue() {
      if (i + 1 >= arguments.length) {
        stderr.writeln('Missing value for $arg');
        exit(2);
      }
      return arguments[++i];
    }

    switch (arg) {
      case '--data-dir':
        dataDir = takeValue();
      case '--key-file':
        keyFile = takeValue();
      case '--now':
        now = takeValue();
      case '--food-base-url':
        foodBaseUrl = takeValue();
      case '--food-user-agent':
        foodUserAgent = takeValue();
      case '-h':
      case '--help':
        stdout.writeln(describe()['usage']);
        exit(0);
      default:
        stderr.writeln('Unknown argument: $arg');
        exit(2);
    }
  }

  if (dataDir == null || keyFile == null) {
    stderr.writeln(describe()['usage'] as String);
    exit(2);
  }
  if (now != null) {
    final parsed = DateTime.tryParse(now);
    if (parsed == null) {
      stderr.writeln('Invalid --now value: $now');
      exit(2);
    }
    setBusinessNow(parsed);
  }

  final store = DataStore(
    dataDir: Directory(dataDir),
    keyFile: File(keyFile),
  );
  final repository = HealthRepository(store);
  await repository.load();
  final foodApi = FoodApiClient(
    baseUrl: foodBaseUrl ?? repository.settings.foodBaseUrl,
    userAgent: foodUserAgent ?? repository.settings.foodUserAgent,
  );

  Future<void> answer(Object? id, Map<String, Object?> response) async {
    final record = <String, Object?>{
      'request_id': id,
      ...response,
    };
    stdout.writeln(jsonEncode(record));
    await stdout.flush();
  }

  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    if (line.trim().isEmpty) continue;
    Object? requestId;
    try {
      final request = jsonDecode(line) as Map<String, Object?>;
      requestId = request['request_id'];
      final op = asString(request['op']);
      final Map<String, Object?> data;
      switch (op) {
        case 'describe':
          data = describe();
        case 'portable.export':
          if (request['ack_plaintext'] != true) {
            throw const CliException(
                'portable.export requires {"ack_plaintext": true}.');
          }
          data = repository.exportDocument();
        case 'portable.import':
          if (request['confirm_replace'] != true) {
            throw const CliException(
                'portable.import requires {"confirm_replace": true}.');
          }
          final document = request['document'];
          if (document is! Map<String, Object?>) {
            throw const CliException('document must be a JSON object.');
          }
          data = await repository.importDocument(document);
        case 'nutrition.day':
          final date = asString(request['date']);
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
            throw const CliException('date must be YYYY-MM-DD.');
          }
          data = repository.daySummary(date).toJson();
        case 'cycle.forecast':
          final on = asString(request['on']);
          if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(on)) {
            throw const CliException('on must be YYYY-MM-DD.');
          }
          data = assessCycle(repository.data.periods, on).toJson();
        case 'food.search':
          final q = asString(request['q']);
          final page = request['page'] == null ? 1 : asInt(request['page'], 1);
          data = (await foodApi.search(q, page: page)).toJson();
        case 'food.lookup':
          data = await foodApi.lookup(asString(request['barcode']));
        default:
          throw CliException('Unknown op: $op');
      }
      await answer(requestId, <String, Object?>{'ok': true, 'data': data});
    } catch (error) {
      await answer(requestId, <String, Object?>{
        'ok': false,
        'error': <String, Object?>{
          'type': error.runtimeType.toString(),
          'message': error.toString(),
        },
      });
    }
  }
}
