import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'core.dart' show Json;

/// The order is shared by the food editor, daily summary and portable schema.
const List<String> nutrientKeys = [
  'kcal',
  'protein',
  'carbs',
  'fat',
  'saturated_fat',
  'sugar',
  'fiber',
  'salt',
  'sodium',
  'caffeine',
  'vitamin_a',
  'vitamin_c',
  'vitamin_d',
  'vitamin_e',
  'vitamin_k',
  'vitamin_b1',
  'vitamin_b2',
  'vitamin_b3',
  'vitamin_b5',
  'vitamin_b6',
  'vitamin_b7',
  'vitamin_b9',
  'vitamin_b12',
  'calcium',
  'iron',
  'magnesium',
  'potassium',
  'zinc',
  'selenium',
  'iodine',
  'phosphorus',
];

const _names = {
  'kcal': ('Kalorien', 'Calories'),
  'protein': ('Protein', 'Protein'),
  'carbs': ('Kohlenhydrate', 'Carbohydrates'),
  'fat': ('Fett', 'Fat'),
  'saturated_fat': ('Gesättigte Fettsäuren', 'Saturated fat'),
  'sugar': ('Zucker', 'Sugars'),
  'fiber': ('Ballaststoffe', 'Fiber'),
  'salt': ('Salz', 'Salt'),
  'sodium': ('Natrium', 'Sodium'),
  'caffeine': ('Koffein', 'Caffeine'),
  'calcium': ('Kalzium', 'Calcium'),
  'iron': ('Eisen', 'Iron'),
  'magnesium': ('Magnesium', 'Magnesium'),
  'potassium': ('Kalium', 'Potassium'),
  'zinc': ('Zink', 'Zinc'),
  'selenium': ('Selen', 'Selenium'),
  'iodine': ('Jod', 'Iodine'),
  'phosphorus': ('Phosphor', 'Phosphorus'),
  'water_ml': ('Wasser', 'Water'),
};

String nutrientName(String key, bool en) {
  if (key.startsWith('vitamin_')) {
    return 'Vitamin ${key.substring(8).toUpperCase()}';
  }
  final names = _names[key]!;
  return en ? names.$2 : names.$1;
}

String nutrientUnit(String key) => switch (key) {
  'water_ml' => 'ml',
  'kcal' => 'kcal',
  'protein' ||
  'carbs' ||
  'fat' ||
  'saturated_fat' ||
  'sugar' ||
  'fiber' ||
  'salt' => 'g',
  'vitamin_a' ||
  'vitamin_d' ||
  'vitamin_k' ||
  'vitamin_b7' ||
  'vitamin_b9' ||
  'vitamin_b12' ||
  'selenium' ||
  'iodine' => 'µg',
  _ => 'mg',
};

const _unitsPerGram = {'g': 1, 'mg': 1000, 'µg': 1000000};

/// Plausibility limits per 100 g or 100 ml, not recommended intake.
num nutrientMax(String key, String unit) {
  final grams = unit == 'ml' ? 300 : 100;
  return grams * (_unitsPerGram[nutrientUnit(key)] ?? 10);
}

double _positive(Object? value) {
  if (value is! num || value <= 0 || !value.isFinite) {
    throw const FormatException('invalid_amount');
  }
  return value.toDouble();
}

/// A meal uses its own snapshot. No implicit g ↔ ml conversion.
Json mealNutrients(Json entry) {
  final food = entry['food'] as Json;
  final amount = _positive(entry['amount']);
  final factor = switch ((entry['unit'], food['unit'])) {
    ('serving', 'g' || 'ml') => _positive(food['serving']),
    ('g', 'g') || ('ml', 'ml') => 1,
    ('ml', 'g') => _positive(food['density']),
    ('g', 'ml') => 1 / _positive(food['density']),
    _ => throw const FormatException('invalid_unit'),
  };
  final portion = amount * factor / 100;
  return {
    for (final n in (food['nutrients'] as Json).entries)
      n.key: (n.value as num) * portion,
  };
}

/// Sparse maps keep a real zero distinct from a missing nutrient. Summing
/// known contributions gives a subtotal when 'missing' contains the key.
Json nutritionDay(List<Json> entries, String date) {
  final totals = <String, num>{};
  final missing = <String, int>{};
  final estimated = <String>{};
  final meals = <Json>[];
  num water = 0;
  num extra = 0;
  for (final e in entries) {
    if (e['date'] != date) continue;
    switch (e['kind']) {
      case 'water':
        water += e['amount'] as num;
      case 'caffeine':
        extra += e['amount'] as num;
      case 'meal':
        final values = mealNutrients(e);
        final estimates = ((e['food']['estimated'] as List?) ?? const [])
            .cast<String>();
        estimated.addAll(estimates);
        for (final key in nutrientKeys) {
          if (values[key] case final num value) {
            totals[key] = (totals[key] ?? 0) + value;
          } else {
            missing[key] = (missing[key] ?? 0) + 1;
          }
        }
        meals.add({
          'id': e['id'],
          'meal': e['meal'],
          'nutrients': values,
          'estimated': estimates,
        });
    }
  }
  if (extra > 0) totals['caffeine'] = (totals['caffeine'] ?? 0) + extra;
  return {
    'date': date,
    'water_ml': water,
    'extra_caffeine_mg': extra,
    'caffeine_mg': totals['caffeine'] ?? 0,
    'totals': totals,
    'missing': missing,
    'estimated': estimated.toList(),
    'meals': meals,
  };
}

// OFF's normalized legacy "nutriments" and structured v3.6 "nutrition"
// use different field shapes but the same nutrient identifiers.
const _offNames = {
  'kcal': ['energy-kcal', 'energy-kj', 'energy'],
  'protein': ['proteins', 'protein'],
  'carbs': ['carbohydrates'],
  'sugar': ['sugars'],
  'fiber': ['fiber', 'fibre'],
  'vitamin_k': ['vitamin-k', 'phylloquinone', 'vitamin-k1'],
  'vitamin_b1': ['vitamin-b1', 'thiamin', 'thiamine'],
  'vitamin_b2': ['vitamin-b2', 'riboflavin'],
  'vitamin_b3': ['vitamin-pp', 'niacin', 'vitamin-b3'],
  'vitamin_b5': ['pantothenic-acid', 'vitamin-b5'],
  'vitamin_b7': ['biotin', 'vitamin-b7', 'vitamin-b8'],
  'vitamin_b9': ['vitamin-b9', 'folates', 'folic-acid', 'folate'],
};

double? _parse(Object? value) {
  final n = switch (value) {
    num v => v.toDouble(),
    String v => double.tryParse(v.trim().replaceAll(',', '.')),
    _ => null,
  };
  return n != null && n.isFinite && n >= 0 ? n : null;
}

double? _convert(double n, String unit, String key) {
  if (unit == nutrientUnit(key)) return n;
  if (key == 'kcal') {
    return switch (unit) {
      'kcal' => n,
      'kj' => n / 4.184,
      _ => null,
    };
  }
  final grams = switch (unit) {
    'g' => n,
    'mg' => n / 1000,
    'µg' || 'μg' || 'ug' || 'mcg' => n / 1000000,
    _ => null,
  };
  return grams == null ? null : grams * _unitsPerGram[nutrientUnit(key)]!;
}

String _offUnit(String id) => switch (id) {
  'energy-kcal' => 'kcal',
  'energy' || 'energy-kj' => 'kj',
  _ => 'g',
};

String _unit(Object? text) => text is String ? text.toLowerCase().trim() : '';

/// Reference quantity for a labelled serving. OFF's serving_quantity is
/// already expressed in g or ml. Never treat a package as a serving by default.
({String unit, double value})? _readServing(Json product) {
  var n = _parse(product['serving_quantity']);
  var unit = _unit(product['serving_quantity_unit']);
  final text = _unit(product['serving_size']);
  final matches = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(ml|cl|dl|l|g|kg|gramm?|grams)\b',
  ).allMatches(text);
  if (matches.length == 1) {
    final match = matches.single;
    final sizeUnit = match[2]!;
    if (n == null) {
      unit = sizeUnit;
      n = _parse(match[1]);
    } else if (unit.isEmpty) {
      // The text may read "25 cl" while serving_quantity is already 250.
      unit = const ['ml', 'cl', 'dl', 'l'].contains(sizeUnit) ? 'ml' : 'g';
    }
  }
  if (n == null) return null;
  switch (unit) {
    case 'ml':
    case 'cl':
    case 'dl':
    case 'l':
      n *= const {'ml': 1, 'cl': 10, 'dl': 100, 'l': 1000}[unit]!;
      unit = 'ml';
    case 'g':
    case 'kg':
    case 'gram':
    case 'gramm':
    case 'grams':
      if (unit == 'kg') n *= 1000;
      unit = 'g';
    case '':
      break;
    default:
      return null;
  }
  if (n < 0.0001 || n > 1000000) return null;
  return (unit: unit, value: n);
}

String? _text(Object? value) {
  if (value is! String) return null;
  final clean = value.replaceAll(RegExp(r'[\x00-\x1f\x7f]+'), ' ').trim();
  if (clean.isEmpty) return null;
  if (clean.length <= 300) return clean;
  // Bounding by code points prevents splitting a surrogate pair.
  return String.fromCharCodes(clean.runes.take(150));
}

final _barcode = RegExp(r'^\d{4,24}$');

String? _code(Object? code) {
  if (code is! int && code is! String) return null;
  final value = code.toString().trim();
  return _barcode.hasMatch(value) ? value : null;
}

/// A single reference basis for a product prevents combining dry and prepared
/// food or a portion and a 100 g declaration into one misleading nutrient map.
class _Reference {
  final String unit;
  final double? serving;
  final Json? nutrients;
  final bool estimated;
  final double scale;

  _Reference(
    this.unit,
    this.serving, [
    this.nutrients,
    this.estimated = false,
    this.scale = 1,
  ]);

  static _Reference? fromSet(
    Json source,
    ({String unit, double value})? portion,
  ) {
    final values = source['nutrients'];
    if (values is! Json || values.isEmpty) return null;
    final per = _unit(source['per']);
    String unit;
    double scale = 1;
    switch (per) {
      case '100ml':
      case '100g':
        unit = per.substring(3);
      case 'serving':
        unit = _unit(source['per_unit']);
        if (unit.isEmpty) unit = portion?.unit ?? '';
        if (!const ['ml', 'g'].contains(unit)) return null;
        final n =
            _parse(source['per_quantity']) ??
            (portion?.unit == unit ? portion?.value : null);
        if (n == null || n < .0001 || n > 1000000) return null;
        scale = 100 / n;
        portion = (unit: unit, value: n);
      default:
        return null;
    }
    return _Reference(
      unit,
      portion == null || (portion.unit.isNotEmpty && portion.unit != unit)
          ? null
          : portion.value,
      values,
      source['source'] == 'estimate',
      scale,
    );
  }

  static _Reference resolve(Json product) {
    final portion = _readServing(product);
    final data = product['nutrition'];
    if (data is Json) {
      final aggregate = data['aggregated_set'];
      if (aggregate is Json &&
          (aggregate['preparation'] == null ||
              aggregate['preparation'] == 'as_sold')) {
        final basis = fromSet(aggregate, portion);
        if (basis != null) return basis;
      }
      final inputs = data['input_sets'];
      if (inputs is List) {
        _Reference? fallback;
        for (final source in inputs.whereType<Json>()) {
          if (source['preparation'] != 'as_sold') continue;
          final basis = fromSet(source, portion);
          if (basis == null) continue;
          if (!basis.estimated && basis.scale == 1) return basis;
          if (fallback == null || fallback.estimated) fallback = basis;
        }
        if (fallback != null) return fallback;
      }
    }
    final unit = switch (_unit(product['nutrition_data_per'])) {
      '100ml' => 'ml',
      '100g' => 'g',
      _ =>
        portion?.unit == 'ml' || _unit(product['product_quantity_unit']) == 'ml'
            ? 'ml'
            : 'g',
    };
    return _Reference(
      unit,
      portion == null || (portion.unit.isNotEmpty && portion.unit != unit)
          ? null
          : portion.value,
    );
  }

  ({double value, bool estimated})? read(Json product, String key) {
    final ids = _offNames[key] ?? [key.replaceAll('_', '-')];
    double? estimate;
    for (final id in ids) {
      final structured = nutrients;
      double? n;
      Object? modifier;
      var approx = estimated;
      var sourceUnit = _offUnit(id);
      if (structured != null) {
        final raw = structured[id];
        if (raw is! Json) continue;
        n = _parse(raw['value']);
        if (raw.containsKey('unit')) sourceUnit = _unit(raw['unit']);
        modifier = raw['modifier'];
        approx |= raw['source'] == 'estimate';
      } else {
        final old = product['nutriments'];
        if (old is! Json) continue;
        // The legacy _unit describes the original label, not these normalized
        // fields. Legacy _100g also carries values per 100 ml on drinks.
        n = _parse(old['${id}_100g']);
        if (n == null && serving != null) {
          final portion = _parse(old['${id}_serving']);
          if (portion != null) n = portion * 100 / serving!;
        }
        if (n == null && old['${id}_unit'] is String) {
          final label = _parse(old['${id}_value']);
          sourceUnit = _unit(old['${id}_unit']);
          if (label != null) {
            n = switch (product['nutrition_data_per']) {
              '100g' || '100ml' => label,
              'serving' when serving != null => label * 100 / serving!,
              _ => null,
            };
          }
        }
        modifier = old['${id}_modifier'];
      }
      if (n == null || !const [null, '', '=', '~', '≈'].contains(modifier)) {
        continue;
      }
      final value = _convert(n * scale, sourceUnit, key);
      if (value == null || !value.isFinite || value > nutrientMax(key, unit)) {
        continue;
      }
      if (approx || modifier == '~' || modifier == '≈') {
        estimate ??= value;
      } else {
        return (value: value, estimated: false);
      }
    }
    return estimate == null ? null : (value: estimate, estimated: true);
  }
}

/// Parse the product object from either endpoint. Unknown values stay absent.
Json offFood(Json product) {
  final code = _code(product['code']);
  if (code == null) throw const FormatException('invalid_response');
  final name =
      _text(product['product_name_de']) ??
      _text(product['product_name']) ??
      _text(product['product_name_en']) ??
      _text(product['generic_name_de']) ??
      _text(product['generic_name']) ??
      _text(product['generic_name_en']) ??
      code;
  final ref = _Reference.resolve(product);
  final values = <String, num>{};
  final estimates = <String>[];
  for (final key in nutrientKeys) {
    final result = ref.read(product, key);
    if (result == null) continue;
    values[key] = result.value;
    if (result.estimated) estimates.add(key);
  }

  // Some records mislabel mg of sodium as g while salt is in g. Don't
  // silently repair source data or include such a value in the daily total.
  if (values['sodium'] case final num sodium) {
    final salt = values['salt'];
    if (salt != null &&
        !estimates.contains('salt') &&
        sodium > 1000 * salt + 10) {
      values.remove('sodium');
      estimates.remove('sodium');
    }
  }
  return {
    'id': 'off-$code',
    'barcode': code,
    'source': 'off',
    'favorite': false,
    'name': name,
    'brand': ?_text(product['brands']),
    'unit': ref.unit,
    'serving': ?ref.serving,
    'nutrients': values,
    if (estimates.isNotEmpty) 'estimated': estimates,
  };
}

const _projection =
    'code,product_name,product_name_de,product_name_en,'
    'generic_name,generic_name_de,generic_name_en,brands,product_quantity_unit,'
    'serving_size,serving_quantity,serving_quantity_unit,nutriments,nutrition,nutrition_data_per';

/// No requests before a caller explicitly searches or submits a barcode.
class FoodApi {
  final Uri _base;
  final String _agent;

  FoodApi(String baseUrl, String userAgent)
    : _base = Uri.parse(baseUrl),
      _agent = userAgent {
    if (_base.scheme != 'https' ||
        _base.host.isEmpty ||
        _base.userInfo.isNotEmpty ||
        _base.hasQuery ||
        _base.hasFragment ||
        !const ['', '/'].contains(_base.path) ||
        _agent.trim().isEmpty ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(_agent)) {
      throw const FormatException('invalid_configuration');
    }
  }

  Future<Json> _get(String path, Map<String, String> params) async {
    final url = _base.replace(
      path: path,
      queryParameters: {...params, 'fields': _projection},
    );
    final client = HttpClient()
      ..userAgent = _agent
      ..connectionTimeout = const Duration(seconds: 7);
    try {
      return await _fetch(client, url).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const FormatException('timeout');
    } on IOException {
      throw const FormatException('network');
    } finally {
      client.close(force: true);
    }
  }

  Future<Json> _fetch(HttpClient client, Uri url) async {
    final request = await client.getUrl(url);
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    if (response.statusCode == 404) throw const FormatException('not_found');
    if (response.statusCode == 429) throw const FormatException('rate_limit');
    if (response.statusCode != 200) throw const FormatException('service');
    final body = BytesBuilder(copy: false);
    await for (final bytes in response) {
      if (body.length + bytes.length > 6 * 1024 * 1024) {
        throw const FormatException('invalid_response');
      }
      body.add(bytes);
    }
    try {
      final json = jsonDecode(utf8.decode(body.takeBytes()));
      if (json is Json) return json;
    } on FormatException {
      // Do not forward response text, which may contain third-party content.
    }
    throw const FormatException('invalid_response');
  }

  Future<Json> search(String q, int page) async {
    q = q.trim();
    if (q.isEmpty || q.length > 300 || page < 1 || page > 1000000) {
      throw const FormatException('invalid_search');
    }
    final result = await _get('/cgi/search.pl', {
      'search_terms': q,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page': '$page',
      'page_size': '20',
    });
    final products = result['products'];
    if (products is! List) throw const FormatException('invalid_response');
    final count = _parse(result['count'])?.toInt();
    final foods = <Json>[
      for (final product in products.take(20).whereType<Json>())
        if (_code(product['code']) != null) offFood(product),
    ];
    if (products.isNotEmpty && foods.isEmpty) {
      throw const FormatException('invalid_response');
    }
    return {
      'foods': foods,
      'page': page,
      'count': count,
      'has_more':
          products.isNotEmpty &&
          (count == null ? products.length >= 20 : page * 20 < count),
    };
  }

  Future<Json> lookup(String barcode) async {
    final code = _code(barcode);
    if (code == null) throw const FormatException('invalid_barcode');
    final result = await _get('/api/v3.6/product/$code.json', {});
    final status = result['result'];
    if (status is Json && status['id'] == 'product_not_found') {
      throw const FormatException('not_found');
    }
    if (result['status'] == 'failure' || result['product'] is! Json) {
      throw const FormatException('invalid_response');
    }
    final food = offFood(result['product']);
    // OFF may canonicalize leading zeros in a barcode.
    if (BigInt.parse(food['barcode']) != BigInt.parse(code)) {
      throw const FormatException('invalid_response');
    }
    return food;
  }
}

String foodError(Object error, bool en) {
  final (de, english) = switch (error is FormatException ? error.message : '') {
    'invalid_barcode' => (
      'Bitte 4 bis 24 Ziffern eingeben.',
      'Enter 4 to 24 digits.',
    ),
    'invalid_search' => (
      'Suchbegriff oder Seite ungültig.',
      'Invalid search term or page.',
    ),
    'not_found' => (
      'Kein Produkt gefunden. Prüfe den Barcode.',
      'Product not found. Check the barcode.',
    ),
    'rate_limit' => (
      'Zu viele Anfragen. Bitte etwas warten.',
      'Too many requests. Please wait a moment.',
    ),
    'timeout' => (
      'Zeitüberschreitung. Versuche es erneut.',
      'Request timed out. Try again.',
    ),
    'invalid_response' => (
      'Die Antwort war unvollständig oder ungültig.',
      'The response was incomplete or invalid.',
    ),
    'network' => (
      'Verbindung fehlgeschlagen. Prüfe den Internetzugang.',
      'Connection failed. Check your internet access.',
    ),
    _ => (
      'Open Food Facts ist gerade nicht erreichbar.',
      'Open Food Facts is currently unavailable.',
    ),
  };
  return en ? english : de;
}
