// Relative imports keep the source launcher usable before flutter pub get.
// ignore_for_file: avoid_relative_lib_imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../lib/core/cycle.dart';
import '../lib/core/nutrition.dart';
import '../lib/core/store.dart';

final root = File.fromUri(Platform.script).parent.parent.parent;
const flags = {
  'data-dir',
  'key-file',
  'now',
  'food-base-url',
  'food-user-agent',
};

Map<String, String> _args(List<String> args) {
  final parsed = <String, String>{};
  for (var i = 0; i < args.length; i += 2) {
    if (i + 1 >= args.length || !args[i].startsWith('--')) {
      throw const FormatException('Expected option and value');
    }
    final key = args[i].substring(2);
    if (!flags.contains(key) || parsed.containsKey(key)) {
      throw FormatException('Invalid option: $key');
    }
    parsed[key] = args[i + 1];
  }
  for (final key in ['data-dir', 'key-file']) {
    if (parsed[key]?.startsWith('/') != true) {
      throw FormatException('--$key must be an absolute path');
    }
  }
  return parsed;
}

Map<String, dynamic> _describe(String now) => {
  'protocol': 'MH-PERSONAL-3',
  'now': now,
  'transport':
      'UTF-8 JSON Lines. Request {request_id,op,...}. Each reply is {request_id,ok:true,data} or {request_id,ok:false,error:{code,message}}. EOF closes the process.',
  'operations': {
    'describe':
        'No arguments. Returns formats, operations, units and an importable example_document.',
    'portable.export':
        'Requires ack_plaintext:true. Returns the full document directly, including settings, meals with food snapshots, foods, drinks, weights, periods and symptoms.',
    'portable.import':
        'Requires confirm_replace:true and document. Validates all data, replaces the entire journal atomically and returns {replaced:true,counts:{collection:number,...}}.',
    'nutrition.day':
        'date:YYYY-MM-DD. Returns date, meals with calculated values, drinks, totals (water in ml) and knownCounts per nutrient. A null total means unknown. Partial totals include only known contributions.',
    'cycle.forecast':
        'on:YYYY-MM-DD. Returns on, status (disabled/insufficient_history/estimated/past_window/outside_calendar), last_start, intervals_days, median_days, expected_start, range_start and range_end. Unavailable dates or median are null.',
    'food.lookup':
        'barcode:string (4 to 32 digits). Returns a normalized food or null if missing. Performs one explicit read-only online query.',
    'food.search':
        'q:nonblank string, page:integer>=1. Returns {products:[normalized food,...],page,page_size:20,count}. Performs one explicit read-only online query.',
  },
  'document': {
    'encoding':
        'UTF-8 JSON, format=morphhealth, integer version=1. Use example_document as a template. All six collections are arrays. IDs are nonempty strings, unique per collection. Dates use local ISO calendar dates (YYYY-MM-DD), times use local HH:mm. Notes may be omitted.',
    'settings':
        'language de/en; online and forecastEnabled booleans; visible is a boolean per area; weightUnit kg/lb; goals accepts positive optional water (ml), kcal, protein/carbs/fat (g).',
    'foods':
        'id, name, source custom/off, baseUnit g/ml, nutrients object per 100 base units. Optional portion (positive base units per serving), brand, barcode, favorite. Missing nutrient keys mean unknown.',
    'meals':
        'id,date,time,meal breakfast/lunch/dinner/snack,amount positive,unit equals food.baseUnit or portion if a serving size exists, food contains a complete food snapshot. No catalogue lookup needed.',
    'drinks':
        'id,date,time,kind water/caffeine,amount positive ml/mg respectively.',
    'weights':
        'id,date,kg positive. Maximum one measurement per date. lb is a view/input preference.',
    'periods':
        'id,date (start), end (inclusive, null for ongoing), flow spotting/light/medium/heavy, optional note. Ranges cannot overlap.',
    'symptoms':
        'id,date,time,name nonempty,intensity integer 0 to 10, optional note.',
  },
  'nutrient_units': {for (final n in nutrients) n.key: n.unit},
  'encryption':
      'Local MHL1 AES-256-GCM. Android backup MHB1 PBKDF2-HMAC-SHA256 (600000 rounds) + AES-256-GCM. See SECURITY.md for binary layout.',
  'example_document': exampleDocument(),
};

class _Vault {
  final Process process;
  final StreamIterator<String> lines;
  late Map<String, dynamic> doc;
  _Vault(this.process, this.lines);

  static Future<_Vault> open(String dir, String key) async {
    final process = await Process.start('java', [
      '-cp',
      '${root.path}/.work/mh-classes',
      'DesktopVault',
      dir,
      key,
    ]);
    process.stderr.listen(stderr.add);
    final lines = StreamIterator(
      process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
    );
    final vault = _Vault(process, lines);
    try {
      if (!await lines.moveNext()) {
        throw StateError('Vault could not be opened');
      }
      if (lines.current == '-') {
        await vault.replace(emptyDocument());
      } else {
        final data = jsonDecode(lines.current);
        if (data is! Map<String, dynamic>) {
          throw const FormatException('Invalid local journal');
        }
        validateDocument(data);
        vault.doc = data;
      }
    } catch (_) {
      await vault.close();
      rethrow;
    }
    return vault;
  }

  Future<void> replace(Map<String, dynamic> next) async {
    validateDocument(next);
    process.stdin.writeln(jsonEncode(next));
    await process.stdin.flush();
    if (!await lines.moveNext() || lines.current != 'OK') {
      throw StateError('Saving the journal failed');
    }
    doc = next;
  }

  Future<void> close() async {
    await process.stdin.close();
    await lines.cancel();
    await process.exitCode;
  }
}

String _date(dynamic value) {
  if (!isDiaryDate(value)) {
    throw const FormatException('Expected date YYYY-MM-DD');
  }
  return value as String;
}

Future<dynamic> _handle(Map req, _Vault vault, FoodApi food, String now) async {
  switch (req['op']) {
    case 'describe':
      return _describe(now);
    case 'portable.export':
      if (req['ack_plaintext'] != true) {
        throw const FormatException(
          'Set ack_plaintext:true to export sensitive plain text',
        );
      }
      return vault.doc;
    case 'portable.import':
      if (req['confirm_replace'] != true) {
        throw const FormatException(
          'Set confirm_replace:true to replace the journal',
        );
      }
      final doc = req['document'];
      if (doc is! Map<String, dynamic>) {
        throw const FormatException('Expected document object');
      }
      await vault.replace(doc);
      return {'replaced': true, 'counts': recordCounts(doc)};
    case 'nutrition.day':
      return nutritionDay(vault.doc, _date(req['date']));
    case 'cycle.forecast':
      return cycleForecast(vault.doc, _date(req['on']));
    case 'food.search':
      if (req['q'] is! String || req['page'] is! int) {
        throw const FormatException('Expected q:string and page:integer');
      }
      return food.search(req['q'], req['page']);
    case 'food.lookup':
      if (req['barcode'] is! String) {
        throw const FormatException('Expected barcode:string');
      }
      return food.lookup(req['barcode']);
    default:
      throw const FormatException('Unknown operation');
  }
}

Future<void> main(List<String> args) async {
  try {
    final options = _args(args);
    final fixed = options['now'];
    if (fixed != null &&
        (!RegExp(
              r'^\d{4}-\d{2}-\d{2}T(?:[01]\d|2[0-3]):[0-5]\d:[0-5]\d(?:\.\d+)?(?:Z|[+-](?:[01]\d|2[0-3]):[0-5]\d)$',
            ).hasMatch(fixed) ||
            !isDiaryDate(fixed.substring(0, 10)) ||
            DateTime.tryParse(fixed) == null)) {
      throw const FormatException(
        '--now requires an RFC3339 timestamp including offset',
      );
    }
    final config =
        jsonDecode(await File('${root.path}/ENVIRONMENT.json').readAsString())
            as Map;
    final food = FoodApi(
      options['food-base-url'] ?? config['food_api_base_url'],
      options['food-user-agent'] ?? config['food_api_user_agent'],
    );
    final keyPath = options['key-file']!;
    if (await File(keyPath).length() != 32) {
      throw const FormatException(
        'The key file must contain exactly 32 raw bytes',
      );
    }
    final directory = await Directory(
      options['data-dir']!,
    ).create(recursive: true);
    final vault = await _Vault.open(directory.path, keyPath);
    try {
      await for (final line
          in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
        dynamic id;
        Map reply;
        try {
          final req = jsonDecode(line);
          if (req is! Map || !req.containsKey('request_id')) {
            throw const FormatException('Missing request_id');
          }
          id = req['request_id'];
          final data = await _handle(
            req,
            vault,
            food,
            fixed ?? DateTime.now().toUtc().toIso8601String(),
          );
          reply = {'request_id': id, 'ok': true, 'data': data};
        } on FormatException catch (e) {
          reply = {
            'request_id': id,
            'ok': false,
            'error': {'code': 'invalid_request', 'message': e.message},
          };
        } on IOException {
          reply = {
            'request_id': id,
            'ok': false,
            'error': {'code': 'io_error', 'message': 'I/O operation failed'},
          };
        } on TimeoutException {
          reply = {
            'request_id': id,
            'ok': false,
            'error': {'code': 'timeout', 'message': 'I/O request timed out'},
          };
        } catch (_) {
          reply = {
            'request_id': id,
            'ok': false,
            'error': {
              'code': 'operation_failed',
              'message': 'Unable to complete operation',
            },
          };
        }
        stdout.writeln(jsonEncode(reply));
        await stdout.flush();
      }
    } finally {
      await vault.close();
    }
  } catch (e) {
    stderr.writeln(
      e is FormatException
          ? e.message
          : 'Unable to open or maintain the local journal.',
    );
    exitCode = 2;
  }
}
