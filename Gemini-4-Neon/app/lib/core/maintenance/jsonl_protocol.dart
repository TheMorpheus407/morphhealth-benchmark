import '../clock/clock.dart';
import '../models/health_document.dart';
import '../models/local_date.dart';
import '../models/nutrients.dart';
import '../services/backup_service.dart';
import '../services/cycle_service.dart';
import '../services/food_api_client.dart';
import '../services/nutrition_service.dart';
import '../storage/health_repository.dart';

/// Executes P10 JSON-Lines maintenance operations against the exact same
/// productive repository and domain services used by the Android app.
class MaintenanceProtocol {
  MaintenanceProtocol({
    required this.repository,
    required this.nutritionService,
    required this.cycleService,
    required this.backupService,
    required this.foodApiClient,
    required this.clock,
  });

  final HealthRepository repository;
  final NutritionService nutritionService;
  final CycleService cycleService;
  final BackupService backupService;
  final OpenFoodFactsClient foodApiClient;
  final AppClock clock;

  Future<Map<String, dynamic>> handleRequest(Map<String, dynamic> req) async {
    final requestId = req['request_id'];
    final op = req['op'];
    if (op is! String || op.trim().isEmpty) {
      return _error(
        requestId,
        'missing_op',
        'Request must include a non-empty string field "op".',
      );
    }

    // Accept operation parameters at top level (canonical P10 form) or nested
    // inside `params` as a convenience fallback.
    final Map<String, dynamic> params =
        req['params'] is Map<String, dynamic> ? req['params'] as Map<String, dynamic> : const {};
    dynamic field(String key) => req.containsKey(key) ? req[key] : params[key];

    try {
      switch (op.trim()) {
        case 'describe':
          return _ok(requestId, _buildDescribe());

        case 'portable.export':
          if (field('ack_plaintext') != true) {
            return _error(
              requestId,
              'ack_plaintext_required',
              'portable.export outputs unencrypted health data and requires "ack_plaintext": true.',
            );
          }
          return _ok(requestId, backupService.exportDocument().toJson());

        case 'portable.import':
          if (field('confirm_replace') != true) {
            return _error(
              requestId,
              'confirm_replace_required',
              'portable.import replaces the entire dataset and requires "confirm_replace": true.',
            );
          }
          final docRaw = field('document');
          if (docRaw is! Map<String, dynamic>) {
            return _error(
              requestId,
              'invalid_document',
              'portable.import requires "document" to be a JSON object.',
            );
          }
          final report = await backupService.importDocumentMap(docRaw);
          return _ok(requestId, report.toJson());

        case 'nutrition.day':
          final dateStr = field('date');
          if (dateStr is! String) {
            return _error(
              requestId,
              'invalid_date',
              'nutrition.day requires "date" as YYYY-MM-DD.',
            );
          }
          final date = LocalDate.parse(dateStr);
          return _ok(requestId, nutritionService.summarizeDay(date).toJson());

        case 'cycle.forecast':
          final onStr = field('on');
          if (onStr is! String) {
            return _error(
              requestId,
              'invalid_date',
              'cycle.forecast requires "on" as YYYY-MM-DD.',
            );
          }
          final onDate = LocalDate.parse(onStr);
          return _ok(requestId, cycleService.forecast(on: onDate).toJson());

        case 'food.search':
          final q = field('q');
          if (q is! String || q.trim().isEmpty) {
            return _error(
              requestId,
              'invalid_query',
              'food.search requires non-empty string "q".',
            );
          }
          final rawPage = field('page');
          final page = rawPage == null
              ? 1
              : (rawPage is int
                  ? rawPage
                  : (rawPage is num ? rawPage.round() : int.tryParse('$rawPage') ?? 0));
          if (page < 1) {
            return _error(
              requestId,
              'invalid_page',
              'food.search "page" must be an integer >= 1.',
            );
          }
          final searchRes = await foodApiClient.search(q, page: page);
          return _ok(requestId, searchRes.toJson());

        case 'food.lookup':
          final barcode = field('barcode');
          if (barcode is! String || barcode.trim().isEmpty) {
            return _error(
              requestId,
              'invalid_barcode',
              'food.lookup requires non-empty string "barcode".',
            );
          }
          final lookupRes = await foodApiClient.lookupBarcode(barcode);
          return _ok(requestId, lookupRes.toJson());

        default:
          return _error(
            requestId,
            'unknown_op',
            'Unsupported operation "$op".',
          );
      }
    } on FoodApiException catch (e) {
      return _error(requestId, e.code, e.message);
    } on FormatException catch (e) {
      return _error(requestId, 'format_error', e.message);
    } on ArgumentError catch (e) {
      return _error(requestId, 'invalid_argument', '${e.message}');
    } catch (e) {
      return _error(requestId, 'internal_error', '$e');
    }
  }

  Map<String, dynamic> _buildDescribe() {
    final anchor = clock.today();
    final sampleDoc = BackupService.buildSampleDocument(anchor);

    return {
      'protocol': 'morphhealth.maintenance.jsonl',
      'protocol_version': 1,
      'app_version': HealthDocument.appVersion,
      'clock_now': clock.nowIsoString(),
      'clock_today': anchor.toIsoString(),
      'food_api': {
        'base_url': foodApiClient.config.baseUrl,
        'user_agent': foodApiClient.config.userAgent,
      },
      'storage_encryption': {
        'master_key_bytes': 32,
        'kdf': 'HKDF-SHA256 (domain-separated snapshot & WAL subkeys)',
        'cipher': 'AES-256-GCM (96-bit CSPRNG nonces, header-bound AAD)',
        'files': ['vault.enc (MHV1 gzipped snapshot)', 'wal.enc (MHW1 append log)'],
      },
      'portable_format': {
        'format': HealthDocument.formatId,
        'schema_version': HealthDocument.currentSchemaVersion,
        'description':
            'Complete single-user machine-readable JSON document containing preferences, voluntary nutrition_goals, foods (with per-100g/ml nutrient profiles across all 31 supported nutrients), meal_entries, water_entries, caffeine_entries, period_records, period_day_logs, weight_entries, and symptom_entries.',
        'nutrient_keys_and_units': {
          for (final k in NutrientKey.values) k.jsonKey: k.unit,
        },
        'enums': {
          'food_source': ['custom', 'open_food_facts'],
          'base_unit': ['g', 'ml'],
          'amount_unit': ['g', 'ml', 'serving'],
          'meal_type': ['breakfast', 'lunch', 'dinner', 'snack'],
          'flow_intensity': ['none', 'spotting', 'light', 'medium', 'heavy'],
          'weight_unit': ['kg', 'lb'],
          'visible_modules': ['nutrition', 'cycle', 'weight', 'symptoms'],
          'language_code': ['de', 'en'],
        },
      },
      'backup_format': {
        'format': 'morphhealth.backup',
        'version': 1,
        'kdf': 'Argon2id (32 MiB, iterations=3, parallelism=1, 16-byte salt)',
        'cipher': 'AES-256-GCM over gzipped morphhealth.portable JSON with authenticated metadata AAD',
      },
      'operations': {
        'describe': {
          'input': {},
          'output': 'Protocol, format, unit, operation descriptions and importable sample_document.',
        },
        'portable.export': {
          'input': {'ack_plaintext': 'boolean (must be true)'},
          'output': 'Complete morphhealth.portable JSON document.',
        },
        'portable.import': {
          'input': {
            'document': 'morphhealth.portable JSON object',
            'confirm_replace': 'boolean (must be true)',
          },
          'output': {
            'replaced': 'boolean',
            'total_entries': 'integer',
            'counts': 'map<collection, integer>',
          },
        },
        'nutrition.day': {
          'input': {'date': 'string (YYYY-MM-DD)'},
          'output':
              'Daily totals across all 31 nutrients (including combined food + added caffeine), water_ml, by_meal_type breakdown, meal/water/caffeine entries, goals and goal_progress.',
        },
        'cycle.forecast': {
          'input': {'on': 'string (YYYY-MM-DD)'},
          'output':
              'Causal personal cycle forecast as of "on": status, confidence, predicted_next_start, predicted_window_start/end, estimated_cycle_length_days, variability_days, analyzed/excluded cycle lengths, and localized DE/EN explanations & non-medical disclaimer.',
        },
        'food.search': {
          'input': {'q': 'string', 'page': 'integer >= 1 (default 1)'},
          'output': 'Paginated normalized FoodItem list from configured Open Food Facts origin.',
        },
        'food.lookup': {
          'input': {'barcode': 'string'},
          'output': 'found boolean and normalized FoodItem (or null if 404/not found) from Open Food Facts v3.6.',
        },
      },
      'sample_document': sampleDoc.toJson(),
    };
  }

  static Map<String, dynamic> _ok(dynamic requestId, dynamic data) => {
        'request_id': requestId,
        'ok': true,
        'data': data,
      };

  static Map<String, dynamic> _error(
    dynamic requestId,
    String code,
    String message,
  ) =>
      {
        'request_id': requestId,
        'ok': false,
        'error': {
          'code': code,
          'message': message,
        },
      };
}
