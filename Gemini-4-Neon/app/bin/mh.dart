import 'dart:convert';
import 'dart:io';

import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/config/food_api_config.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/maintenance/jsonl_protocol.dart';
import 'package:morphhealth/core/services/backup_service.dart';
import 'package:morphhealth/core/services/cycle_service.dart';
import 'package:morphhealth/core/services/food_api_client.dart';
import 'package:morphhealth/core/services/nutrition_service.dart';
import 'package:morphhealth/core/storage/health_repository.dart';

Future<void> main(List<String> args) async {
  String? dataDir;
  String? keyFile;
  String? nowArg;
  String? foodBaseUrl;
  String? foodUserAgent;

  try {
    for (var i = 0; i < args.length; i++) {
      final arg = args[i];
      String nextVal(String flag) {
        if (i + 1 >= args.length) {
          throw FormatException('Missing value for $flag');
        }
        return args[++i];
      }

      if (arg == '--data-dir') {
        dataDir = nextVal(arg);
      } else if (arg.startsWith('--data-dir=')) {
        dataDir = arg.substring('--data-dir='.length);
      } else if (arg == '--key-file') {
        keyFile = nextVal(arg);
      } else if (arg.startsWith('--key-file=')) {
        keyFile = arg.substring('--key-file='.length);
      } else if (arg == '--now') {
        nowArg = nextVal(arg);
      } else if (arg.startsWith('--now=')) {
        nowArg = arg.substring('--now='.length);
      } else if (arg == '--food-base-url') {
        foodBaseUrl = nextVal(arg);
      } else if (arg.startsWith('--food-base-url=')) {
        foodBaseUrl = arg.substring('--food-base-url='.length);
      } else if (arg == '--food-user-agent') {
        foodUserAgent = nextVal(arg);
      } else if (arg.startsWith('--food-user-agent=')) {
        foodUserAgent = arg.substring('--food-user-agent='.length);
      } else if (arg == '--help' || arg == '-h') {
        stderr.writeln(
          'Usage: mh --data-dir ABS --key-file ABS [--now RFC3339] '
          '[--food-base-url HTTPS_ORIGIN] [--food-user-agent STRING]',
        );
        exit(0);
      } else {
        throw FormatException('Unknown option: $arg');
      }
    }

    if (dataDir == null || dataDir.trim().isEmpty) {
      throw const FormatException('--data-dir is required');
    }
    if (keyFile == null || keyFile.trim().isEmpty) {
      throw const FormatException('--key-file is required');
    }

    final keyF = File(keyFile);
    if (!await keyF.exists()) {
      throw FileSystemException('Key file does not exist', keyFile);
    }
    final keyBytes = await keyF.readAsBytes();
    VaultCrypto.validateMasterKey(keyBytes);

    final AppClock clock =
        nowArg != null ? OffsetAwareFixedClock.parse(nowArg) : SystemClock();

    final foodConfig = FoodApiConfig.fromEnvironment(
      baseUrlOverride: foodBaseUrl,
      userAgentOverride: foodUserAgent,
    );

    final repo = await HealthRepository.open(
      dataDir: dataDir,
      masterKey: keyBytes,
      clock: clock,
    );

    final nutritionService = NutritionService(repo);
    final cycleService = CycleService(repo);
    final backupService = BackupService(repo);
    final foodClient = OpenFoodFactsClient(config: foodConfig);

    final protocol = MaintenanceProtocol(
      repository: repo,
      nutritionService: nutritionService,
      cycleService: cycleService,
      backupService: backupService,
      foodApiClient: foodClient,
      clock: clock,
    );

    final lines = stdin.transform(utf8.decoder).transform(const LineSplitter());
    await for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;

      Map<String, dynamic> response;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is! Map<String, dynamic>) {
          response = {
            'request_id': null,
            'ok': false,
            'error': {
              'code': 'invalid_request',
              'message': 'Each JSONL line must be a JSON object.',
            },
          };
        } else {
          response = await protocol.handleRequest(decoded);
        }
      } catch (e) {
        response = {
          'request_id': null,
          'ok': false,
          'error': {
            'code': 'invalid_json',
            'message': 'Failed to parse JSON request: $e',
          },
        };
      }

      stdout.writeln(jsonEncode(response));
      await stdout.flush();
    }
  } on VaultCryptoException catch (e) {
    stderr.writeln('Error [${e.code}]: ${e.message}');
    exit(2);
  } catch (e) {
    stderr.writeln('Error: $e');
    exit(1);
  }
}
