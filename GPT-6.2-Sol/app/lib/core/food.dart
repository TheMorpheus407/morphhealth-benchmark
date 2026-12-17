import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'domain.dart';

class FoodApiException implements Exception {
  const FoodApiException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => message;
}

class FoodClient {
  FoodClient({
    required String baseUrl,
    required String userAgent,
    HttpClient Function()? httpClientFactory,
  }) : _origin = _parseOrigin(baseUrl),
       _userAgent = _validateAgent(userAgent),
       _client = (httpClientFactory ?? HttpClient.new)() {
    _client.connectionTimeout = const Duration(seconds: 10);
  }

  final Uri _origin;
  final String _userAgent;
  final HttpClient _client;

  static const pageSize = 20;
  static const _fields =
      'code,product_name,product_name_de,product_name_en,generic_name,brands,'
      'product_quantity_unit,serving_quantity,serving_quantity_unit,serving_size,'
      'nutrition,nutriments';
  static const _timeout = Duration(seconds: 18);
  static const _maxResponseBytes = 6 * 1024 * 1024;

  static Uri _parseOrigin(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.path.isNotEmpty && uri.path != '/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw const FormatException('Food API base URL must be an HTTPS origin.');
    }
    return uri;
  }

  static String _validateAgent(String value) {
    if (value.trim().isEmpty || value.contains(RegExp(r'[\x00-\x1F\x7F]'))) {
      throw const FormatException('Invalid Food API User-Agent.');
    }
    return value;
  }

  Future<Json> search(String q, int page, {String language = 'de'}) async {
    final query = q.trim();
    if (query.isEmpty || query.length > 250 || page < 1 || page > 1000000) {
      throw const FoodApiException('invalid_input', 'Invalid food search.');
    }
    final result = await _get('/cgi/search.pl', {
      'search_terms': query,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page': '$page',
      'page_size': '$pageSize',
      'fields': _fields,
    });
    final raw = result?['products'];
    if (raw is! List) {
      throw const FoodApiException('invalid_response', 'Missing product list.');
    }
    final products = <Json>[];
    final seen = <String>{};
    for (final item in raw) {
      final food = foodFromOff(item, language: language);
      if (food != null && seen.add(food['id'] as String)) products.add(food);
    }
    final count = _numeric(result?['count'])?.toInt();
    return {
      'query': query,
      'page': page,
      'pageSize': pageSize,
      'count': count ?? (page - 1) * pageSize + raw.length,
      'hasMore': count == null
          ? raw.length >= pageSize
          : count > page * pageSize,
      'products': products,
    };
  }

  Future<Json> lookup(String barcode, {String language = 'de'}) async {
    final code = barcode.trim();
    if (!isBarcode(code)) {
      throw const FoodApiException('invalid_input', 'Invalid barcode.');
    }
    final result = await _get('/api/v3.6/product/$code.json', {
      'fields': _fields,
    }, allowNotFound: true);
    final resultType = _map(result?['result'])?['id'];
    final status = result?['status'];
    if (result == null || resultType == 'product_not_found' || status == 0) {
      return {'barcode': code, 'product': null};
    }
    final product = foodFromOff(
      result['product'],
      barcode: code,
      language: language,
    );
    if (product == null) {
      throw const FoodApiException('invalid_response', 'Missing product data.');
    }
    return {'barcode': code, 'product': product};
  }

  Future<Json?> _get(
    String path,
    Map<String, String> params, {
    bool allowNotFound = false,
  }) async {
    final uri = _origin.replace(path: path, queryParameters: params);
    try {
      final request = await _client.getUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers
        ..set(HttpHeaders.userAgentHeader, _userAgent)
        ..set(HttpHeaders.acceptHeader, 'application/json');

      final response = await request.close().timeout(
        _timeout,
        onTimeout: () {
          request.abort();
          throw TimeoutException('Food API response timed out.');
        },
      );
      if (allowNotFound && response.statusCode == HttpStatus.notFound) {
        await response.drain<void>().timeout(_timeout);
        return null;
      }
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().timeout(_timeout);
        throw FoodApiException(
          'http_error',
          'Food API returned HTTP ${response.statusCode}.',
        );
      }
      if (response.contentLength > _maxResponseBytes) {
        request.abort();
        throw const FoodApiException(
          'invalid_response',
          'Food API response was too large.',
        );
      }

      var length = 0;
      final body = StringBuffer();
      final bytes = response.map((chunk) {
        length += chunk.length;
        if (length > _maxResponseBytes) {
          throw const FoodApiException(
            'invalid_response',
            'Food API response was too large.',
          );
        }
        return chunk;
      });
      await for (final text in utf8.decoder.bind(bytes).timeout(_timeout)) {
        body.write(text);
      }
      final decoded = _map(jsonDecode(body.toString()));
      if (decoded == null) {
        throw const FoodApiException(
          'invalid_response',
          'Food API response was not an object.',
        );
      }
      return decoded;
    } on TimeoutException {
      throw const FoodApiException(
        'timeout',
        'The food database took too long to respond.',
      );
    } on IOException {
      throw const FoodApiException(
        'network_error',
        'The food database could not be reached securely.',
      );
    } on FormatException {
      throw const FoodApiException(
        'invalid_response',
        'The food database returned unreadable data.',
      );
    }
  }

  void close() => _client.close(force: true);
}

const _offKeys = <String, List<String>>{
  'kcal': ['energy-kcal', 'energy-kj', 'energy'],
  'protein': ['proteins'],
  'carbs': ['carbohydrates'],
  'fat': ['fat'],
  'saturatedFat': ['saturated-fat'],
  'sugar': ['sugars'],
  'fiber': ['fiber', 'fibre'],
  'salt': ['salt'],
  'sodium': ['sodium'],
  'caffeine': ['caffeine'],
  'vitaminA': ['vitamin-a'],
  'vitaminC': ['vitamin-c'],
  'vitaminD': ['vitamin-d'],
  'vitaminE': ['vitamin-e'],
  'vitaminK': ['vitamin-k', 'vitamin-k1', 'vitamin-k2'],
  'vitaminB1': ['vitamin-b1', 'thiamin', 'thiamine'],
  'vitaminB2': ['vitamin-b2', 'riboflavin'],
  'vitaminB3': ['vitamin-pp', 'vitamin-b3', 'niacin'],
  'vitaminB5': ['pantothenic-acid', 'vitamin-b5'],
  'vitaminB6': ['vitamin-b6'],
  'vitaminB7': ['biotin', 'vitamin-b7', 'vitamin-b8'],
  'vitaminB9': ['vitamin-b9', 'folates', 'folic-acid'],
  'vitaminB12': ['vitamin-b12'],
  'calcium': ['calcium'],
  'iron': ['iron'],
  'magnesium': ['magnesium'],
  'potassium': ['potassium'],
  'zinc': ['zinc'],
  'selenium': ['selenium'],
  'iodine': ['iodine'],
  'phosphorus': ['phosphorus'],
};

/// Reads the v3 nutrition schema and the legacy search projection into the
/// same per-100-g or per-100-ml food model used by the diary.
Json? foodFromOff(Object? value, {String? barcode, String language = 'de'}) {
  final product = _map(value);
  if (product == null) return null;
  final code = _text(product['code']) ?? barcode;
  if (code == null || !isBarcode(code)) return null;
  final name =
      _text(product['product_name_$language']) ??
      _text(product['product_name']) ??
      _text(product['product_name_en']) ??
      _text(product['product_name_de']) ??
      _text(product['generic_name']) ??
      code;
  final brand = _text(product['brands']);
  final packageUnit = _basis(product['product_quantity_unit']);
  final serving = _serving(product);
  final preferredBasis = packageUnit ?? serving?.unit ?? 'g';
  final facts = _nutritionFacts(product, preferredBasis, serving?.unit);
  return {
    'id': 'off:$code',
    'source': 'off',
    'barcode': code,
    'name': name,
    'brand': ?brand,
    'basis': facts.unit,
    if (serving != null && serving.unit == facts.unit)
      'portionAmount': serving.amount,
    'nutrients': facts.values,
  };
}

typedef _Facts = ({String unit, Json values});
typedef _Amount = ({String unit, num amount});

_Facts _nutritionFacts(
  Json product,
  String preferredBasis,
  String? servingUnit,
) {
  final nutrition = _map(product['nutrition']);
  final aggregate = _map(nutrition?['aggregated_set']);
  final rawInputs = nutrition?['input_sets'];
  final inputSets = <Json>[
    if (rawInputs is List)
      for (final raw in rawInputs)
        if (_map(raw) case final Json set)
          if (set['preparation'] == 'as_sold' || set['preparation'] == null)
            set,
  ];

  for (final unit in [preferredBasis, preferredBasis == 'ml' ? 'g' : 'ml']) {
    final candidates =
        inputSets.where((set) => set['per'] == '100$unit').toList()
          ..sort((a, b) => _sourcePriority(b).compareTo(_sourcePriority(a)));
    final values = <String, dynamic>{};
    for (final set in candidates) {
      values.addAll(_fillFromSet(set, excluding: values.keys));
    }
    if (aggregate?['per'] == '100$unit' &&
        aggregate?['preparation'] != 'prepared') {
      values.addAll(_fillFromSet(aggregate!, excluding: values.keys));
    }
    if (values.isNotEmpty) return (unit: unit, values: values);
  }

  final legacy = _map(product['nutriments']);
  if (legacy != null) {
    // Legacy OFF uses _100g for standardized facts on both mass and volume
    // labels. Packaging size can be in millilitres even when the measured
    // serving is in grams, so prefer the serving unit when it is available.
    final explicitVolume = legacy.keys.any((key) => key.endsWith('_100ml'));
    final unit = explicitVolume ? 'ml' : servingUnit ?? preferredBasis;
    final suffix = explicitVolume ? '_100ml' : '_100g';
    final values = <String, dynamic>{};
    for (final nutrient in nutrients) {
      for (final key in _offKeys[nutrient.key]!) {
        final value = _numeric(legacy['$key$suffix']);
        if (value == null) continue;
        // Legacy values are normalized to grams, kJ or kcal regardless of
        // the _unit field that describes the user's entered amount.
        final converted = _convert(value, _defaultUnit(key), nutrient.unit);
        if (converted != null) {
          values[nutrient.key] = converted;
          break;
        }
      }
    }
    if (values.isNotEmpty) return (unit: unit, values: values);
  }

  for (final set in inputSets) {
    final servingUnit = _text(set['per_unit']);
    final unit = _basis(servingUnit);
    final quantity = _numeric(set['per_quantity']);
    if (set['per'] != 'serving' ||
        unit == null ||
        quantity == null ||
        quantity == 0) {
      continue;
    }
    final values = _fillFromSet(
      set,
      factor: 100 / (quantity * _basisFactor(servingUnit)),
    );
    if (values.isNotEmpty) return (unit: unit, values: values);
  }
  return (unit: preferredBasis, values: {});
}

int _sourcePriority(Json set) => switch (set['source']) {
  'packaging' => 3,
  'manufacturer' => 2,
  'estimate' => 0,
  _ => 1,
};

Json _fillFromSet(
  Json set, {
  Iterable<String> excluding = const [],
  double factor = 1,
}) {
  final values = _map(set['nutrients']);
  if (values == null) return {};
  final results = <String, dynamic>{};
  for (final nutrient in nutrients) {
    if (excluding.contains(nutrient.key)) continue;
    for (final key in _offKeys[nutrient.key]!) {
      final fact = _map(values[key]);
      final value =
          _numeric(fact?['value']) ??
          _numeric(fact?['value_computed']) ??
          _numeric(fact?['value_string']);
      if (value == null) continue;
      final unit = _text(fact?['unit']) ?? _defaultUnit(key);
      final converted = _convert(value * factor, unit, nutrient.unit);
      if (converted != null) {
        results[nutrient.key] = converted;
        break;
      }
    }
  }
  return results;
}

String _defaultUnit(String key) => switch (key) {
  'energy-kcal' => 'kcal',
  'energy' || 'energy-kj' => 'kJ',
  _ => 'g',
};

num? _convert(num value, String from, String to) {
  final source = from.trim().toLowerCase().replaceAll('μ', 'µ');
  final target = to.toLowerCase();
  if (source == target) return _numeric(value);
  if (target == 'kcal' && source == 'kj') return _numeric(value / 4.184);
  const grams = {
    'kg': 1000.0,
    'g': 1.0,
    'mg': 0.001,
    'µg': 0.000001,
    'ug': 0.000001,
    'mcg': 0.000001,
  };
  final fromGrams = grams[source];
  final toGrams = grams[target];
  if (fromGrams == null || toGrams == null) return null;
  return _numeric(value * fromGrams / toGrams);
}

_Amount? _serving(Json product) {
  final quantity = _numeric(product['serving_quantity']);
  final rawUnit = _text(product['serving_quantity_unit'])?.toLowerCase();
  final unit = _basis(rawUnit);
  if (quantity != null && quantity > 0 && unit != null) {
    return (unit: unit, amount: quantity * _basisFactor(rawUnit));
  }

  final size = _text(product['serving_size']);
  if (size == null) return null;
  final match = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(ml|cl|dl|l|kg|g)\b',
    caseSensitive: false,
  ).firstMatch(size);
  final amount = _numeric(match?.group(1));
  final parsedUnit = _basis(match?.group(2));
  if (amount == null || amount == 0 || parsedUnit == null) return null;
  return (unit: parsedUnit, amount: amount * _basisFactor(match?.group(2)));
}

String? _basis(Object? value) => switch (_text(value)?.toLowerCase()) {
  'g' || 'kg' => 'g',
  'ml' || 'cl' || 'dl' || 'l' => 'ml',
  _ => null,
};

int _basisFactor(String? unit) => switch (unit?.toLowerCase()) {
  'kg' || 'l' => 1000,
  'dl' => 100,
  'cl' => 10,
  _ => 1,
};

Json? _map(Object? value) => value is Json ? value : null;

num? _numeric(Object? value) {
  final num? parsed = switch (value) {
    final num number => number,
    final String text => num.tryParse(text.trim().replaceFirst(',', '.')),
    _ => null,
  };
  return parsed != null && parsed.isFinite && parsed >= 0 && parsed <= 1e12
      ? parsed
      : null;
}

String? _text(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  if (text.isEmpty) return null;
  return text.length > 400 ? text.substring(0, 400) : text;
}
