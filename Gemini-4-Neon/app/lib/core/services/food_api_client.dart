import 'dart:convert';
import 'dart:io';

import '../config/food_api_config.dart';
import '../models/food_item.dart';
import '../models/nutrients.dart';

class FoodHttpResponse {
  const FoodHttpResponse({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}

class FoodApiException implements Exception {
  const FoodApiException(this.code, this.message, {this.statusCode});

  final String code;
  final String message;
  final int? statusCode;

  @override
  String toString() => 'FoodApiException($code): $message';
}

/// Pluggable HTTPS transport:
/// - Linux CLI (`./mh`) uses [DartIoFoodHttpTransport] (`dart:io` HttpClient
///   with system TLS trust — never bypassing certificate verification).
/// - Android app uses Kotlin `HttpsURLConnection` (honoring Android Conscrypt
///   system CA store) with zero TLS bypass.
/// - Tests inject a deterministic mock transport.
abstract class FoodHttpTransport {
  Future<FoodHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  });
}

class DartIoFoodHttpTransport implements FoodHttpTransport {
  DartIoFoodHttpTransport({HttpClient? client}) : _client = client;

  final HttpClient? _client;

  @override
  Future<FoodHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (uri.scheme != 'https') {
      throw const FoodApiException(
        'https_required',
        'Only HTTPS origins are permitted for Open Food Facts requests.',
      );
    }
    final ownsClient = _client == null;
    final client = _client ?? HttpClient();
    client.connectionTimeout = timeout;
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      for (final entry in headers.entries) {
        request.headers.set(entry.key, entry.value);
      }
      final response = await request.close().timeout(timeout);
      final body = await response.transform(utf8.decoder).join().timeout(timeout);
      return FoodHttpResponse(statusCode: response.statusCode, body: body);
    } on HandshakeException catch (e) {
      throw FoodApiException('tls_error', 'TLS verification failed: $e');
    } on SocketException catch (e) {
      throw FoodApiException('network_error', 'Network error: ${e.message}');
    } on HttpException catch (e) {
      throw FoodApiException('http_error', 'HTTP error: ${e.message}');
    } finally {
      if (ownsClient) {
        client.close(force: false);
      }
    }
  }
}

class FoodLookupResult {
  const FoodLookupResult({
    required this.barcode,
    required this.found,
    this.product,
  });

  final String barcode;
  final bool found;
  final FoodItem? product;

  Map<String, dynamic> toJson() => {
        'barcode': barcode,
        'found': found,
        'product': product?.toJson(),
      };
}

class FoodSearchResult {
  const FoodSearchResult({
    required this.query,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.products,
  });

  final String query;
  final int page;
  final int pageSize;
  final int totalCount;
  final List<FoodItem> products;

  bool get hasMore => page * pageSize < totalCount && products.isNotEmpty;

  Map<String, dynamic> toJson() => {
        'query': query,
        'page': page,
        'page_size': pageSize,
        'total_count': totalCount,
        'has_more': hasMore,
        'products': products.map((p) => p.toJson()).toList(),
      };
}

/// Read-only Open Food Facts client implementing the P08 contract:
/// - `GET {base}/api/v3.6/product/{barcode}.json`
/// - `GET {base}/cgi/search.pl?search_terms={q}&search_simple=1&action=process&json=1&page={p}&page_size=20`
///
/// Supports both v3.6 `product.nutrition.aggregated_set.nutrients` and
/// `/cgi/search.pl` `product.nutriments`, mapping all 31 MorphHealth nutrients
/// with explicit unit normalization (`g`, `mg`, `µg`, `kcal`, `kJ`).
class OpenFoodFactsClient {
  OpenFoodFactsClient({
    required this.config,
    FoodHttpTransport? transport,
  }) : _transport = transport ?? DartIoFoodHttpTransport();

  static const int defaultPageSize = 20;

  static const String _fieldsProjection =
      'code,product_name,product_name_de,product_name_en,brands,quantity,'
      'serving_size,serving_quantity,serving_quantity_unit,'
      'nutrition_data_per,nutrition,nutriments,'
      'image_front_small_url,image_front_thumb_url';

  final FoodApiConfig config;
  final FoodHttpTransport _transport;

  Map<String, String> get _headers => {
        'User-Agent': config.userAgent,
        'Accept': 'application/json',
      };

  Future<FoodLookupResult> lookupBarcode(String rawBarcode) async {
    final barcode = rawBarcode.trim().replaceAll(RegExp(r'\s+'), '');
    if (barcode.isEmpty || !RegExp(r'^[0-9A-Za-z._-]+$').hasMatch(barcode)) {
      throw FoodApiException(
        'invalid_barcode',
        'Invalid barcode "$rawBarcode".',
      );
    }

    final uri = Uri.parse(
      '${config.baseUrl}/api/v3.6/product/${Uri.encodeComponent(barcode)}.json',
    ).replace(queryParameters: {'fields': _fieldsProjection});

    final response = await _transport.get(uri, headers: _headers);
    if (response.statusCode == 404) {
      return FoodLookupResult(barcode: barcode, found: false);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FoodApiException(
        'http_status',
        'Open Food Facts returned HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    final decoded = _decodeJsonMap(response.body);
    final status = decoded['status']?.toString().toLowerCase();
    final resultId =
        (decoded['result'] is Map ? (decoded['result'] as Map)['id'] : null)
            ?.toString()
            .toLowerCase();
    final productRaw = decoded['product'];

    if (status == 'failure' ||
        resultId == 'product_not_found' ||
        productRaw is! Map<String, dynamic>) {
      return FoodLookupResult(barcode: barcode, found: false);
    }

    final food = parseProduct(productRaw, fallbackCode: barcode);
    return FoodLookupResult(
      barcode: food.barcode ?? barcode,
      found: true,
      product: food,
    );
  }

  Future<FoodSearchResult> search(String rawQuery, {int page = 1}) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      return FoodSearchResult(
        query: '',
        page: 1,
        pageSize: defaultPageSize,
        totalCount: 0,
        products: const [],
      );
    }
    final safePage = page < 1 ? 1 : page;
    final uri = Uri.parse('${config.baseUrl}/cgi/search.pl').replace(
      queryParameters: {
        'search_terms': query,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page': '$safePage',
        'page_size': '$defaultPageSize',
        'fields': _fieldsProjection,
      },
    );

    final response = await _transport.get(uri, headers: _headers);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw FoodApiException(
        'http_status',
        'Open Food Facts search returned HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    final decoded = _decodeJsonMap(response.body);
    final count = _toInt(decoded['count']) ?? 0;
    final rawProducts = decoded['products'];
    final products = <FoodItem>[];
    if (rawProducts is List) {
      for (final item in rawProducts) {
        if (item is Map<String, dynamic>) {
          final parsed = parseProduct(item);
          if (parsed.name.isNotEmpty) {
            products.add(parsed);
          }
        }
      }
    }

    return FoodSearchResult(
      query: query,
      page: safePage,
      pageSize: defaultPageSize,
      totalCount: count,
      products: products,
    );
  }

  /// Parses an Open Food Facts product object (either v3.6 or search.pl) into
  /// a normalized [FoodItem] with all 31 MorphHealth nutrients.
  static FoodItem parseProduct(
    Map<String, dynamic> p, {
    String? fallbackCode,
  }) {
    final code = _cleanStr(p['code']) ?? fallbackCode ?? '';
    final nameDe = _cleanStr(p['product_name_de']);
    final nameEn = _cleanStr(p['product_name_en']);
    final nameGeneric = _cleanStr(p['product_name']);
    final primaryName = nameDe ?? nameGeneric ?? nameEn ?? code;
    final brand = _cleanStr(p['brands']);
    final imageUrl = _cleanStr(p['image_front_small_url']) ??
        _cleanStr(p['image_front_thumb_url']);

    // Determine serving size & unit.
    final servingLabel = _cleanStr(p['serving_size']);
    var servingSize = _toDouble(p['serving_quantity']);
    var servingUnit = _parseBaseUnitOrNull(_cleanStr(p['serving_quantity_unit']));
    if ((servingSize == null || servingSize <= 0) && servingLabel != null) {
      final parsedServing = _parseServingFromLabel(servingLabel);
      if (parsedServing != null) {
        servingSize = parsedServing.$1;
        servingUnit ??= parsedServing.$2;
      }
    }

    // Determine base unit (100g vs 100ml).
    BaseUnit baseUnit = BaseUnit.g;
    final nutritionObj = p['nutrition'];
    Map<String, dynamic>? aggSet;
    if (nutritionObj is Map<String, dynamic> &&
        nutritionObj['aggregated_set'] is Map<String, dynamic>) {
      aggSet = nutritionObj['aggregated_set'] as Map<String, dynamic>;
      final aggPer = _cleanStr(aggSet['per'])?.toLowerCase();
      if (aggPer == '100ml') {
        baseUnit = BaseUnit.ml;
      }
    }
    final ndp = _cleanStr(p['nutrition_data_per'])?.toLowerCase();
    if (ndp == '100ml') {
      baseUnit = BaseUnit.ml;
    } else if (servingUnit == BaseUnit.ml && baseUnit == BaseUnit.g) {
      // Drinks often declare nutrition_data_per as 100g in OFF even when serving is ml.
      // Keep 100g when OFF explicitly states 100g, so 100g/ml conversions stay consistent
      // (density defaults to 1.0 g/ml).
    }

    // Extract nutrients: prefer v3.6 nutrition.aggregated_set.nutrients, fall back
    // to legacy nutriments map.
    final nutrients = _extractNutrients(
      aggSet: aggSet,
      nutriments: p['nutriments'] is Map<String, dynamic>
          ? p['nutriments'] as Map<String, dynamic>
          : null,
      servingSize: servingSize,
    );

    return FoodItem(
      id: code.isNotEmpty ? 'off_$code' : 'off_${primaryName.hashCode}',
      name: primaryName,
      nameDe: nameDe,
      nameEn: nameEn,
      brand: brand,
      barcode: code.isNotEmpty ? code : null,
      source: FoodSource.openFoodFacts,
      baseUnit: baseUnit,
      servingSize: servingSize != null && servingSize > 0 ? servingSize : null,
      servingUnit: servingUnit,
      servingLabel: servingLabel,
      nutrientsPer100: nutrients,
      isFavorite: false,
      imageUrl: imageUrl,
      createdAt: '',
      updatedAt: '',
    );
  }

  /// Mapping table from each MorphHealth [NutrientKey] to Open Food Facts
  /// nutrient identifiers in priority order.
  static const Map<NutrientKey, List<String>> _offAliases = {
    NutrientKey.proteinG: ['proteins'],
    NutrientKey.carbsG: ['carbohydrates'],
    NutrientKey.fatG: ['fat'],
    NutrientKey.saturatedFatG: ['saturated-fat'],
    NutrientKey.sugarsG: ['sugars'],
    NutrientKey.fiberG: ['fiber'],
    NutrientKey.saltG: ['salt'],
    NutrientKey.sodiumMg: ['sodium'],
    NutrientKey.caffeineMg: ['caffeine'],
    NutrientKey.vitaminAUg: ['vitamin-a', 'retinol'],
    NutrientKey.vitaminCMg: ['vitamin-c', 'ascorbic-acid'],
    NutrientKey.vitaminDUg: ['vitamin-d'],
    NutrientKey.vitaminEMg: ['vitamin-e'],
    NutrientKey.vitaminKUg: ['vitamin-k', 'phylloquinone'],
    NutrientKey.vitaminB1Mg: ['vitamin-b1', 'thiamin'],
    NutrientKey.vitaminB2Mg: ['vitamin-b2', 'riboflavin'],
    NutrientKey.vitaminB3Mg: ['vitamin-pp', 'vitamin-b3', 'niacin'],
    NutrientKey.vitaminB5Mg: ['pantothenic-acid', 'vitamin-b5'],
    NutrientKey.vitaminB6Mg: ['vitamin-b6', 'pyridoxine'],
    NutrientKey.vitaminB7Ug: ['biotin', 'vitamin-b7'],
    NutrientKey.vitaminB9Ug: ['vitamin-b9', 'folates', 'folic-acid'],
    NutrientKey.vitaminB12Ug: ['vitamin-b12', 'cobalamin'],
    NutrientKey.calciumMg: ['calcium'],
    NutrientKey.ironMg: ['iron'],
    NutrientKey.magnesiumMg: ['magnesium'],
    NutrientKey.potassiumMg: ['potassium'],
    NutrientKey.zincMg: ['zinc'],
    NutrientKey.seleniumUg: ['selenium'],
    NutrientKey.iodineUg: ['iodine'],
    NutrientKey.phosphorusMg: ['phosphorus'],
  };

  static NutrientProfile _extractNutrients({
    Map<String, dynamic>? aggSet,
    Map<String, dynamic>? nutriments,
    double? servingSize,
  }) {
    final values = <NutrientKey, double>{};

    final aggNutrients =
        aggSet?['nutrients'] is Map<String, dynamic>
            ? aggSet!['nutrients'] as Map<String, dynamic>
            : null;

    // 1) Energy (kcal)
    final kcal = _extractEnergyKcal(
      aggNutrients: aggNutrients,
      nutriments: nutriments,
      servingSize: servingSize,
    );
    if (kcal != null && kcal >= 0) {
      values[NutrientKey.caloriesKcal] = kcal;
    }

    // 2) All other 30 mass-based nutrients
    for (final entry in _offAliases.entries) {
      final key = entry.key;
      final aliases = entry.value;
      double? parsed;

      if (aggNutrients != null) {
        parsed = _extractFromV36(aggNutrients, aliases, targetUnit: key.unit);
      }
      if (parsed == null && nutriments != null) {
        parsed = _extractFromLegacyNutriments(
          nutriments,
          aliases,
          targetUnit: key.unit,
          servingSize: servingSize,
        );
      }

      if (parsed != null && parsed.isFinite && parsed >= 0) {
        values[key] = parsed;
      }
    }

    return NutrientProfile(values);
  }

  static double? _extractEnergyKcal({
    Map<String, dynamic>? aggNutrients,
    Map<String, dynamic>? nutriments,
    double? servingSize,
  }) {
    if (aggNutrients != null) {
      final kcalObj = aggNutrients['energy-kcal'];
      if (kcalObj is Map<String, dynamic>) {
        final v = _toDouble(kcalObj['value']);
        final u = _cleanStr(kcalObj['unit'])?.toLowerCase() ?? 'kcal';
        if (v != null && v >= 0) {
          return u == 'kj' ? v / 4.184 : v;
        }
      }
      for (final k in const ['energy-kj', 'energy']) {
        final obj = aggNutrients[k];
        if (obj is Map<String, dynamic>) {
          final v = _toDouble(obj['value']);
          final u = _cleanStr(obj['unit'])?.toLowerCase() ?? 'kj';
          if (v != null && v >= 0) {
            return u == 'kcal' ? v : v / 4.184;
          }
        }
      }
    }

    if (nutriments != null) {
      final kcal100 = _toDouble(nutriments['energy-kcal_100g']);
      if (kcal100 != null && kcal100 >= 0) return kcal100;

      final kj100 = _toDouble(nutriments['energy-kj_100g']);
      if (kj100 != null && kj100 >= 0) return kj100 / 4.184;

      final energy100 = _toDouble(nutriments['energy_100g']);
      if (energy100 != null && energy100 >= 0) {
        final u = _cleanStr(nutriments['energy_unit'])?.toLowerCase() ?? 'kj';
        // Note: in OFF nutriments, `energy_100g` is normalized in kJ unless unit is explicitly kcal and no kJ exists.
        return u == 'kcal' && energy100 < 950 ? energy100 : energy100 / 4.184;
      }

      if (servingSize != null && servingSize > 0) {
        final kcalServing = _toDouble(nutriments['energy-kcal_serving']);
        if (kcalServing != null && kcalServing >= 0) {
          return kcalServing * (100.0 / servingSize);
        }
      }
    }
    return null;
  }

  static double? _extractFromV36(
    Map<String, dynamic> aggNutrients,
    List<String> aliases, {
    required String targetUnit,
  }) {
    for (final alias in aliases) {
      final obj = aggNutrients[alias];
      if (obj is Map<String, dynamic>) {
        final rawVal = _toDouble(obj['value']);
        if (rawVal == null || !rawVal.isFinite || rawVal < 0) continue;
        final unit = _cleanStr(obj['unit']) ?? 'g';
        return _convertMassUnit(rawVal, fromUnit: unit, toUnit: targetUnit);
      }
    }
    return null;
  }

  static double? _extractFromLegacyNutriments(
    Map<String, dynamic> nutriments,
    List<String> aliases, {
    required String targetUnit,
    double? servingSize,
  }) {
    for (final alias in aliases) {
      // In OFF legacy nutriments, `*_100g` is ALWAYS normalized to grams (g)
      // for mass nutrients (regardless of `*_unit` which describes `*_value`).
      final val100 = _toDouble(nutriments['${alias}_100g']);
      if (val100 != null && val100.isFinite && val100 >= 0) {
        return _convertMassUnit(val100, fromUnit: 'g', toUnit: targetUnit);
      }

      if (servingSize != null && servingSize > 0) {
        final valServing = _toDouble(nutriments['${alias}_serving']);
        if (valServing != null && valServing.isFinite && valServing >= 0) {
          final per100G = valServing * (100.0 / servingSize);
          return _convertMassUnit(per100G, fromUnit: 'g', toUnit: targetUnit);
        }
      }

      final valBare = _toDouble(nutriments[alias]);
      if (valBare != null && valBare.isFinite && valBare >= 0) {
        return _convertMassUnit(valBare, fromUnit: 'g', toUnit: targetUnit);
      }
    }
    return null;
  }

  static double? _convertMassUnit(
    double value, {
    required String fromUnit,
    required String toUnit,
  }) {
    final from = fromUnit.trim().toLowerCase();
    double grams;
    switch (from) {
      case 'g':
      case 'gram':
      case 'grams':
        grams = value;
      case 'mg':
        grams = value / 1000.0;
      case 'µg':
      case 'μg':
      case 'ug':
      case 'mcg':
        grams = value / 1000000.0;
      case 'kg':
        grams = value * 1000.0;
      default:
        // Ignore non-mass units such as '%' or 'IU' that cannot be safely converted.
        return null;
    }

    switch (toUnit) {
      case 'g':
        return grams;
      case 'mg':
        return grams * 1000.0;
      case 'µg':
        return grams * 1000000.0;
      default:
        return grams;
    }
  }

  static (double, BaseUnit)? _parseServingFromLabel(String label) {
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(ml|g)\b',
      caseSensitive: false,
    ).firstMatch(label);
    if (match == null) return null;
    final numStr = match.group(1)!.replaceAll(',', '.');
    final qty = double.tryParse(numStr);
    if (qty == null || qty <= 0) return null;
    final unit =
        match.group(2)!.toLowerCase() == 'ml' ? BaseUnit.ml : BaseUnit.g;
    return (qty, unit);
  }

  static BaseUnit? _parseBaseUnitOrNull(String? raw) {
    if (raw == null) return null;
    final l = raw.trim().toLowerCase();
    if (l == 'ml') return BaseUnit.ml;
    if (l == 'g') return BaseUnit.g;
    return null;
  }

  static Map<String, dynamic> _decodeJsonMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const FoodApiException(
          'invalid_json',
          'Open Food Facts response root is not a JSON object.',
        );
      }
      return decoded;
    } on FoodApiException {
      rethrow;
    } catch (e) {
      throw FoodApiException('invalid_json', 'Failed to parse JSON: $e');
    }
  }

  static String? _cleanStr(dynamic v) {
    if (v is! String) return null;
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  static double? _toDouble(dynamic v) {
    if (v is num && v.isFinite) return v.toDouble();
    if (v is String) {
      final parsed = double.tryParse(v.trim().replaceAll(',', '.'));
      if (parsed != null && parsed.isFinite) return parsed;
    }
    return null;
  }

  static int? _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num && v.isFinite) return v.round();
    if (v is String) return int.tryParse(v.trim());
    return null;
  }
}
