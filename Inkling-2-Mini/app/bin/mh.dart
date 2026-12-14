// Lokaler Wartungszugang ("mh") - JSON-Lines über stdin/stdout.
// Nutzt dieselben produktiven Fachfunktionen wie die App (shared/).

import 'dart:convert';
import 'dart:io';

import 'package:morphhealth/shared/data_service.dart';
import 'package:morphhealth/shared/storage.dart';
import 'package:morphhealth/shared/models.dart';
import 'package:morphhealth/shared/day.dart';
import 'package:morphhealth/shared/cycle.dart';
import 'package:morphhealth/shared/food_api.dart';
import 'package:morphhealth/shared/nutrition.dart';

const supportedOps = [
  'describe',
  'portable.export',
  'portable.import',
  'nutrition.day',
  'cycle.forecast',
  'food.search',
  'food.lookup',
];

Map<String, dynamic> _describe() {
  final sampleData = HealthData(
    nutritionEntries: [
      NutritionEntry(
        id: 'beispiel-1',
        foodId: 'custom:beispiel-food',
        foodName: 'Beispiel-Lebensmittel',
        unit: QuantityUnit.grams,
        quantity: 150,
        meal: Meal.breakfast,
        when: LocalDateTime('2026-09-20', '07:30'),
        per100g: NutrientValues({'energyKcal': 200, 'protein': 8, 'carbs': 30, 'fat': 5}),
      ),
    ],
    customFoods: [
      CustomFood(
        id: 'beispiel-food',
        name: 'Beispiel-Lebensmittel',
        sourceKind: 'custom',
        portionSize: 100,
        portionUnit: 'g',
        per100g: NutrientValues({'energyKcal': 200, 'protein': 8, 'carbs': 30, 'fat': 5}),
        favorite: true,
      ),
    ],
    waterLogs: [WaterLog(id: 'w1', date: '2026-09-20', ml: 350)],
    caffeineLogs: [CaffeineLog(id: 'c1', date: '2026-09-20', mg: 75)],
    weightEntries: [WeightEntry(id: 'w1', date: '2026-09-20', kg: 78.5)],
    symptoms: [SymptomEntry(id: 's1', name: 'Beispielsymptom', intensity: 4, date: '2026-09-20', time: '09:00', note: 'Beispielnotiz')],
    periods: [PeriodRecord(id: 'p1', start: '2026-09-10', end: '2026-09-15', intensity: FlowIntensity.medium, note: 'Beispiel')],
  );
  final doc = DataDocument(exportedAt: '2026-09-23T00:00:00Z', data: sampleData);

  return {
    'format': 'morphhealth-data',
    'formatVersion': 1,
    'storage': {
      'file': 'morphhealth.db',
      'encoding': 'binär file',
      'cipher': 'AES-256-GCM, 12 Byte zufälliger Nonce, 32 Byte Schlüssel',
      'key': '32 rohe Bytes, externer Schlüsseldatei (mh-CLI) bzw. Keystore-gesicherte App-Speicherung',
      'fileLayout': ['magic "MH01" (4 Bytes)', 'Nonce (12 Bytes)', 'Ciphertext + MAC'],
    },
    'backupFile': {
      'fileLayout': ['magic "MHFB" (4 Bytes)', 'Salt (16 Bytes)', 'Nonce + Ciphertext + MAC'],
      'kdf': 'Argon2id(memory=19456 KiB (19 MiB), parallelism=1, iterations=2, hashLength=32)',
      'cipher': 'AES-256-GCM, 12 Byte Nonce',
    },
    'dataDocumentFormat': {
      'jsonKeys': ['format', 'version', 'exportedAt', 'data'],
      'dataKeys': ['settings', 'customFoods', 'nutritionEntries', 'waterLogs', 'caffeineLogs', 'weightEntries', 'symptoms', 'periods'],
      'fields': {
        'settings': ['weightUnit (kg|lb)', 'locale (system|de|en)', 'cycleForecastEnabled (bool)', 'overviewSections ({nutrition|cycle|weight|symptoms: bool})', 'targets ({waterMl?, caloriesKcal?, proteinG?, carbsG?, fatG?})'],
        'customFoods': ['id', 'name', 'sourceKind (custom|off)', 'brand?', 'barcode?', 'portionSize?', 'portionUnit? (g|ml)', 'per100g (object, 31 Nährstoff-Schlüsselliste)', 'favorite (bool)', 'createdAt?'],
        'nutritionEntries': ['id', 'foodId', 'foodName', 'foodBrand?', 'foodBarcode?', 'unit (g|ml|portion)', 'quantity', 'meal (breakfast|lunch|dinner|snack)', 'when ({date YYYY-MM-DD, time HH:mm?})', 'per100g', 'portionSize?', 'portionUnit?', 'createdAt?'],
        'waterLogs': ['id', 'date', 'ml', 'time?'],
        'caffeineLogs': ['id', 'date', 'mg', 'time?'],
        'weightEntries': ['id', 'date', 'kg', 'time?'],
        'symptoms': ['id', 'name', 'intensity (0..10)', 'date', 'time?', 'note?'],
        'periods': ['id', 'start (YYYY-MM-DD)', 'end? (YYYY-MM-DD, null = läuft)', 'intensity (spotting|light|medium|heavy)', 'note?'],
      },
      'nutrientKeys': Nutrients.all.map((n) => n.key).toList(),
      'nutrientSemantics': 'Alle Nährstoffwerte in Gramm (Energie in kcal) pro 100 g/ml. null = unbekannt.',
    },
    'operations': {
      'describe': 'Beschreibung + Beispieldokument (importierbar)',
      'portable.export': 'Eingabe: {ack_plaintext: true}. Ausgabe: {document} – vollständiger Export.',
      'portable.import': 'Eingabe: {document, confirm_replace: true}. Ausgabe: {replaced, counts, source}.',
      'nutrition.day': 'Eingabe: {date: "YYYY-MM-DD"}. Ausgabe: Tagesernährung (entries, totals, waterMl, caffeineMg, ...).',
      'cycle.forecast': 'Eingabe: {on: "YYYY-MM-DD"}. Ausgabe: {on, enabled, forecast}.',
      'food.search': 'Eingabe: {q, page?}. Ausgabe: {query, page, count, products[]}.',
      'food.lookup': 'Eingabe: {barcode}. Ausgabe: Normalisiertes Produkt (per100g, servingSize, ...).',
    },
    'exampleDocument': doc.toJson(),
  };
}

Future<List<int>> _loadKeyFile(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw FormatException('Schlüsseldatei nicht gefunden: $path');
  }
  final bytes = await file.readAsBytes();
  if (bytes.length != 32) {
    throw FormatException('Schlüsseldatei muss genau 32 Bytes enthalten (gefunden: ${bytes.length}).');
  }
  return bytes;
}

Future<dynamic> _op(
  Map<String, dynamic> request,
  String? dataDir,
  Future<List<int>> Function()? loadKey,
  DateTime effectiveNow,
  String? foodBaseUrl,
  String? foodUserAgent,
) async {
  final op = request['op'] as String?;
  switch (op) {
    case 'describe':
      return _describe();

    case 'portable.export':
      final ack = request['ack_plaintext'] == true;
      if (!ack) throw const FormatException('portable.export benötigt "ack_plaintext": true.');
      if (dataDir == null || loadKey == null) {
        throw const FormatException('portable.export benötigt --data-dir und --key-file.');
      }
      final key = await loadKey();
      final service = DataService(EncryptedFileStore(Directory(dataDir)));
      final data = await service.load(key);
      return {'document': service.exportDocument(data, exportedAt: effectiveNow.toUtc().toIso8601String())};

    case 'portable.import':
      final confirm = request['confirm_replace'] == true;
      if (!confirm) throw const FormatException('portable.import benötigt "confirm_replace": true.');
      final document = request['document'];
      if (document is! Map<String, dynamic>) {
        throw const FormatException('portable.import benötigt "document" als JSON-Objekt.');
      }
      if (dataDir == null || loadKey == null) {
        throw const FormatException('portable.import benötigt --data-dir und --key-file.');
      }
      final key = await loadKey();
      final service = DataService(EncryptedFileStore(Directory(dataDir)));
      final data = service.import(jsonEncode(document));
      await service.save(key, data, exportedAt: effectiveNow.toUtc().toIso8601String());
      return {
        'replaced': true,
        'counts': data.counts(),
        'source': 'document',
      };

    case 'nutrition.day':
      final date = request['date'] as String?;
      if (date == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
        throw const FormatException('nutrition.day benötigt "date" als YYYY-MM-DD.');
      }
      if (dataDir == null || loadKey == null) {
        throw const FormatException('nutrition.day benötigt --data-dir und --key-file.');
      }
      final key = await loadKey();
      final service = DataService(EncryptedFileStore(Directory(dataDir)));
      final data = await service.load(key);
      return nutritionDay(data, date, null).toJson();

    case 'cycle.forecast':
      final on = request['on'] as String?;
      if (on == null || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(on)) {
        throw const FormatException('cycle.forecast benötigt "on" als YYYY-MM-DD.');
      }
      if (dataDir == null || loadKey == null) {
        throw const FormatException('cycle.forecast benötigt --data-dir und --key-file.');
      }
      final key = await loadKey();
      final service = DataService(EncryptedFileStore(Directory(dataDir)));
      final data = await service.load(key);
      final enabled = data.settings.cycleForecastEnabled;
      final forecast = forecastCycle(data.periods, on, data.settings.locale, enabled);
      return {
        'on': on,
        'enabled': enabled,
        'forecast': forecast.toJson(),
      };

    case 'food.search':
      final q = request['q'] as String?;
      if (q == null || q.trim().isEmpty) throw const FormatException('food.search benötigt "q".');
      _requireFoodParts(foodBaseUrl, foodUserAgent);
      final page = (request['page'] as num?)?.toInt() ?? 1;
      final repo = FoodRepository(baseUrl: foodBaseUrl!, userAgent: foodUserAgent!);
      final products = await repo.search(q, page: page);
      return {
        'query': q,
        'page': page,
        'count': products.length,
        'products': products.map((p) => p.toJson()).toList(),
      };

    case 'food.lookup':
      final barcode = request['barcode'] as String?;
      if (barcode == null || barcode.trim().isEmpty) throw const FormatException('food.lookup benötigt "barcode".');
      _requireFoodParts(foodBaseUrl, foodUserAgent);
      final repo = FoodRepository(baseUrl: foodBaseUrl!, userAgent: foodUserAgent!);
      final product = await repo.lookup(barcode.trim());
      return product.toJson();

    default:
      throw FormatException('Unbekannte Operation "$op". Erlaubt: ${supportedOps.join(', ')}.');
  }
}

void _requireFoodParts(String? baseUrl, String? userAgent) {
  if (baseUrl == null || baseUrl.trim().isEmpty) {
    throw const FormatException('food-ops benötigen --food-base-url.');
  }
  if (userAgent == null || userAgent.trim().isEmpty) {
    throw const FormatException('food-ops benötigen --food-user-agent.');
  }
}

void _respond(String? requestId, bool ok, Map<String, dynamic> body) {
  final response = <String, dynamic>{
    'request_id': requestId,
    'ok': ok,
    ...body,
  };
  stdout.writeln(jsonEncode(response));
}

Future<void> main(List<String> args) async {
  String? dataDir;
  String? keyFile;
  String? foodBaseUrl;
  String? foodUserAgent;
  DateTime? nowOverride;

  for (int i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--data-dir':
        dataDir = args[++i];
        break;
      case '--key-file':
        keyFile = args[++i];
        break;
      case '--food-base-url':
        foodBaseUrl = args[++i];
        break;
      case '--food-user-agent':
        foodUserAgent = args[++i];
        break;
      case '--now':
        nowOverride = DateTime.parse(args[++i]);
        break;
      default:
        stderr.writeln('Unbekannte Option: $arg');
        exit(2);
    }
  }

  Future<List<int>> Function()? loadKey;
  if (keyFile != null) {
    final keyFilePath = keyFile;
    loadKey = () => _loadKeyFile(keyFilePath);
  }

  final clock = nowOverride ?? DateTime.now();

  final input = stdin.transform(utf8.decoder).transform(const LineSplitter());
  await for (final line in input) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) continue;
    Map<String, dynamic>? request;
    try {
      request = jsonDecode(trimmed) as Map<String, dynamic>;
    } catch (e) {
      _respond(null, false, {'error': 'Ungültige Anfrage: kein JSON.'});
      continue;
    }
    final id = (request['request_id'] as String?) ?? 'unknown';
    try {
      final data = await _op(request, dataDir, loadKey, clock, foodBaseUrl, foodUserAgent);
      _respond(id, true, {'data': data});
    } catch (e) {
      _respond(id, false, {'error': e.toString()});
    }
  }
}
