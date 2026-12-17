import 'dart:async';
import 'dart:convert';
import 'dart:io';

class Nutrient {
  final String key, unit, de, en, off;
  const Nutrient(this.key, this.unit, this.de, this.en, this.off);
}

const nutrients = [
  Nutrient('kcal', 'kcal', 'Energie', 'Energy', 'energy-kcal'),
  Nutrient('protein', 'g', 'Protein', 'Protein', 'proteins'),
  Nutrient('carbs', 'g', 'Kohlenhydrate', 'Carbohydrates', 'carbohydrates'),
  Nutrient('fat', 'g', 'Fett', 'Fat', 'fat'),
  Nutrient(
    'saturatedFat',
    'g',
    'Gesättigte Fettsäuren',
    'Saturated fat',
    'saturated-fat',
  ),
  Nutrient('sugar', 'g', 'Zucker', 'Sugars', 'sugars'),
  Nutrient('fiber', 'g', 'Ballaststoffe', 'Fibre', 'fiber'),
  Nutrient('salt', 'g', 'Salz', 'Salt', 'salt'),
  Nutrient('sodium', 'mg', 'Natrium', 'Sodium', 'sodium'),
  Nutrient('caffeine', 'mg', 'Koffein', 'Caffeine', 'caffeine'),
  Nutrient('vitaminA', 'µg', 'Vitamin A', 'Vitamin A', 'vitamin-a'),
  Nutrient('vitaminC', 'mg', 'Vitamin C', 'Vitamin C', 'vitamin-c'),
  Nutrient('vitaminD', 'µg', 'Vitamin D', 'Vitamin D', 'vitamin-d'),
  Nutrient('vitaminE', 'mg', 'Vitamin E', 'Vitamin E', 'vitamin-e'),
  Nutrient('vitaminK', 'µg', 'Vitamin K', 'Vitamin K', 'vitamin-k'),
  Nutrient('vitaminB1', 'mg', 'Vitamin B1', 'Vitamin B1', 'vitamin-b1'),
  Nutrient('vitaminB2', 'mg', 'Vitamin B2', 'Vitamin B2', 'vitamin-b2'),
  Nutrient(
    'vitaminB3',
    'mg',
    'Vitamin B3 · Niacin',
    'Vitamin B3 · Niacin',
    'vitamin-pp',
  ),
  Nutrient('vitaminB5', 'mg', 'Vitamin B5', 'Vitamin B5', 'pantothenic-acid'),
  Nutrient('vitaminB6', 'mg', 'Vitamin B6', 'Vitamin B6', 'vitamin-b6'),
  Nutrient(
    'vitaminB7',
    'µg',
    'Vitamin B7 · Biotin',
    'Vitamin B7 · Biotin',
    'biotin',
  ),
  Nutrient(
    'vitaminB9',
    'µg',
    'Vitamin B9 · Folat',
    'Vitamin B9 · Folate',
    'vitamin-b9',
  ),
  Nutrient('vitaminB12', 'µg', 'Vitamin B12', 'Vitamin B12', 'vitamin-b12'),
  Nutrient('calcium', 'mg', 'Kalzium', 'Calcium', 'calcium'),
  Nutrient('iron', 'mg', 'Eisen', 'Iron', 'iron'),
  Nutrient('magnesium', 'mg', 'Magnesium', 'Magnesium', 'magnesium'),
  Nutrient('potassium', 'mg', 'Kalium', 'Potassium', 'potassium'),
  Nutrient('zinc', 'mg', 'Zink', 'Zinc', 'zinc'),
  Nutrient('selenium', 'µg', 'Selen', 'Selenium', 'selenium'),
  Nutrient('iodine', 'µg', 'Jod', 'Iodine', 'iodine'),
  Nutrient('phosphorus', 'mg', 'Phosphor', 'Phosphorus', 'phosphorus'),
];

const mealTypes = ['breakfast', 'lunch', 'dinner', 'snack'];
const goalKeys = ['water', 'kcal', 'protein', 'carbs', 'fat'];
final _nutrientKeys = nutrients.map((n) => n.key).toSet();
bool _quantity(dynamic v, {bool positive = false}) =>
    v is num && v.isFinite && (positive ? v > 0 : v >= 0) && v <= 1e12;

void validateGoals(Map goals) {
  for (final e in goals.entries) {
    if (!goalKeys.contains(e.key) || !_quantity(e.value, positive: true)) {
      throw FormatException('Invalid goal: ${e.key}');
    }
  }
}

void _validateFood(Map f) {
  for (final key in ['id', 'name']) {
    if (f[key] is! String || (f[key] as String).trim().isEmpty) {
      throw FormatException('Food requires $key');
    }
  }
  if (!['g', 'ml'].contains(f['baseUnit']) ||
      !['custom', 'off'].contains(f['source'])) {
    throw const FormatException('Invalid food baseUnit/source');
  }
  if (f['portion'] != null && !_quantity(f['portion'], positive: true)) {
    throw const FormatException('Invalid portion');
  }
  if ((f['favorite'] != null && f['favorite'] is! bool) ||
      (f['barcode'] != null && f['barcode'] is! String) ||
      (f['brand'] != null && f['brand'] is! String)) {
    throw const FormatException('Invalid food properties');
  }
  final values = f['nutrients'];
  if (values is! Map) throw const FormatException('Food requires nutrients');
  for (final e in values.entries) {
    if (!_nutrientKeys.contains(e.key) || !_quantity(e.value)) {
      throw FormatException('Invalid nutrient: ${e.key}');
    }
  }
}

void validateNutritionRow(String collection, Map row) {
  switch (collection) {
    case 'foods':
      _validateFood(row);
    case 'meals':
      final food = row['food'];
      if (food is! Map) throw const FormatException('Meal requires a food');
      _validateFood(food);
      if (!mealTypes.contains(row['meal']) ||
          !_quantity(row['amount'], positive: true) ||
          (row['unit'] != food['baseUnit'] &&
              !(row['unit'] == 'portion' && food['portion'] != null))) {
        throw const FormatException('Invalid meal, amount or unit');
      }
    case 'drinks':
      if (!['water', 'caffeine'].contains(row['kind']) ||
          !_quantity(row['amount'], positive: true)) {
        throw const FormatException('Invalid drink kind/amount');
      }
  }
}

Map<String, double> mealNutrients(Map row) {
  final food = row['food'] as Map;
  final factor =
      (row['amount'] as num) /
      100 *
      (row['unit'] == 'portion' ? food['portion'] as num : 1);
  return {
    for (final e in (food['nutrients'] as Map).entries)
      e.key as String: (e.value as num) * factor,
  };
}

/// Missing nutrient values remain unknown. Partial totals include only the
/// known contributions; knownCounts reports coverage among meal entries.
Map<String, dynamic> nutritionDay(Map<String, dynamic> doc, String date) {
  final totals = <String, double?>{
    for (final n in nutrients) n.key: 0,
    'water': 0,
  };
  final counts = {for (final n in nutrients) n.key: 0};
  final meals = <Map<String, dynamic>>[];
  final drinks = <Map<String, dynamic>>[];
  for (final row in doc['meals'] as List) {
    if (row['date'] != date) continue;
    final values = mealNutrients(row);
    meals.add({...row as Map<String, dynamic>, 'values': values});
    for (final e in values.entries) {
      totals[e.key] = totals[e.key]! + e.value;
      counts[e.key] = counts[e.key]! + 1;
    }
  }
  if (meals.isNotEmpty) {
    for (final n in nutrients) {
      if (counts[n.key] == 0) totals[n.key] = null;
    }
  }
  for (final row in doc['drinks'] as List) {
    if (row['date'] != date) continue;
    drinks.add(row as Map<String, dynamic>);
    final k = row['kind'] as String;
    totals[k] = (totals[k] ?? 0) + (row['amount'] as num);
  }
  int byTime(Map a, Map b) =>
      (a['time'] as String).compareTo(b['time'] as String);
  meals.sort(byTime);
  drinks.sort(byTime);
  return {
    'date': date,
    'totals': totals,
    'knownCounts': counts,
    'meals': meals,
    'drinks': drinks,
  };
}

double? _number(dynamic raw) {
  final n = raw is num
      ? raw.toDouble()
      : (raw is String ? double.tryParse(raw) : null);
  return n != null && n.isFinite && n >= 0 ? n : null;
}

const _grams = {
  'g': 1.0,
  'mg': 0.001,
  'µg': 0.000001,
  'ug': 0.000001,
  'mcg': 0.000001,
};
double? _converted(double value, String from, String to) {
  if (from == to) return value;
  if (from == 'kJ' && to == 'kcal') return value / 4.184;
  final a = _grams[from.replaceAll('μ', 'µ')], b = _grams[to];
  return a == null || b == null ? null : value * a / b;
}

const _aliases = {
  'vitamin-pp': ['niacin', 'vitamin-b3'],
  'pantothenic-acid': ['vitamin-b5'],
  'biotin': ['vitamin-b7'],
  'vitamin-b9': ['folates', 'folic-acid'],
  'energy-kcal': ['energy-kj', 'energy'],
};

class _OffSet {
  const _OffSet(this.unit, this.scale, this.cells, this.source);
  final String unit, source;
  final double scale;
  final Map cells;

  static _OffSet? parse(dynamic raw) {
    if (raw is! Map ||
        raw['nutrients'] is! Map ||
        (raw['preparation'] != null && raw['preparation'] != 'as_sold')) {
      return null;
    }
    final basis = raw['per'];
    if (basis == '100g' || basis == '100ml') {
      return _OffSet(
        basis == '100ml' ? 'ml' : 'g',
        1,
        raw['nutrients'],
        raw['source']?.toString() ?? '',
      );
    }
    final quantity = _number(raw['per_quantity']), unit = raw['per_unit'];
    if (basis == 'serving' &&
        quantity != null &&
        quantity > 0 &&
        (unit == 'g' || unit == 'ml')) {
      return _OffSet(
        unit,
        100 / quantity,
        raw['nutrients'],
        raw['source']?.toString() ?? '',
      );
    }
    return null;
  }

  double? read(List<String> names, String target) {
    // Prefer a reported value, including an explicit kJ value, before a value
    // that OFF computed from other nutrients.
    for (final key in ['value', 'value_computed']) {
      for (final name in names) {
        final cell = cells[name];
        if (cell is! Map || cell['unit'] is! String) continue;
        final n = _number(cell[key]);
        if (n == null) continue;
        final v = _converted(n * scale, cell['unit'], target);
        if (v != null && _quantity(v)) return v;
      }
    }
    return null;
  }
}

Map<String, dynamic>? normalizeOffFood(Map p) {
  final code = p['code']?.toString();
  if (code == null || code.trim().isEmpty) return null;
  final nutrition = p['nutrition'];
  final aggregate = nutrition is Map
      ? _OffSet.parse(nutrition['aggregated_set'])
      : null;
  final inputs = nutrition is Map ? nutrition['input_sets'] : null;
  final sets = <_OffSet>[?aggregate];
  if (inputs is List) {
    final candidates = inputs.map(_OffSet.parse).nonNulls.toList();
    // Source precedence follows the OFF contract; the server's aggregate is
    // authoritative when available. Never combine amounts per gram and per ml.
    const priority = ['manufacturer', 'packaging', 'usda', 'estimate'];
    for (final source in priority) {
      sets.addAll(candidates.where((set) => set.source == source));
    }
    sets.addAll(candidates.where((set) => !priority.contains(set.source)));
  }
  final legacy = p['nutriments'] is Map ? p['nutriments'] as Map : const {};
  final legacyUnit = switch (p['nutrition_data_per']) {
    '100ml' => 'ml',
    '100g' => 'g',
    _ =>
      (p['serving_quantity_unit'] ?? p['product_quantity_unit']) == 'ml'
          ? 'ml'
          : 'g',
  };
  final unit = sets.firstOrNull?.unit ?? legacyUnit;
  final values = <String, double>{};
  for (final nutrient in nutrients) {
    final names = [nutrient.off, ...?_aliases[nutrient.off]];
    for (final set in sets) {
      if (set.unit != unit) continue;
      final value = set.read(names, nutrient.unit);
      if (value != null) {
        values[nutrient.key] = value;
        break;
      }
    }
    if (values.containsKey(nutrient.key) || unit != legacyUnit) continue;
    // Legacy _100g columns are canonical even when *_unit reports the
    // contributor's label units, such as mg, instead of grams.
    for (final name in names) {
      final value = _number(legacy['${name}_100g']);
      if (value == null) continue;
      final from = name == 'energy-kcal'
          ? 'kcal'
          : nutrient.key == 'kcal'
          ? 'kJ'
          : 'g';
      final normalized = _converted(value, from, nutrient.unit);
      if (normalized != null && _quantity(normalized)) {
        values[nutrient.key] = normalized;
        break;
      }
    }
  }
  final name = [
    p['product_name'],
    p['product_name_de'],
    p['product_name_en'],
    p['generic_name'],
    code,
  ].whereType<String>().firstWhere((v) => v.trim().isNotEmpty).trim();
  final portion = _number(p['serving_quantity']);
  final explicitUnit = p['serving_quantity_unit'];
  final labelUnit = RegExp(
    r'(ml|g)\s*\)?$',
    caseSensitive: false,
  ).firstMatch('${p['serving_size']}')?.group(1)?.toLowerCase();
  return {
    'id': 'off-$code',
    'barcode': code,
    'name': name,
    'source': 'off',
    'baseUnit': unit,
    if (p['brands'] is String && (p['brands'] as String).isNotEmpty)
      'brand': p['brands'],
    if (portion != null &&
        _quantity(portion, positive: true) &&
        (explicitUnit ?? labelUnit ?? unit) == unit)
      'portion': portion,
    'nutrients': values,
  };
}

class FoodApi {
  final Uri _base;
  final String userAgent;
  static const _fields =
      'code,product_name,product_name_de,product_name_en,generic_name,brands,nutrition,nutriments,nutrition_data_per,product_quantity_unit,serving_size,serving_quantity,serving_quantity_unit';

  FoodApi(String baseUrl, this.userAgent) : _base = Uri.parse(baseUrl) {
    if (_base.scheme != 'https' ||
        _base.host.isEmpty ||
        _base.userInfo.isNotEmpty ||
        (_base.path != '' && _base.path != '/') ||
        _base.hasQuery ||
        _base.hasFragment) {
      throw const FormatException('food-base-url must be an HTTPS origin');
    }
    if (userAgent.trim().isEmpty || userAgent.contains(RegExp(r'[\r\n]'))) {
      throw const FormatException('Invalid food user agent');
    }
  }

  Future<Map?> _get(
    String path,
    Map<String, String> params, {
    bool allowMissing = false,
  }) async {
    final client = HttpClient()
      ..userAgent = userAgent
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final request = await client.getUrl(
        _base.replace(
          path: path,
          queryParameters: {...params, 'fields': _fields},
        ),
      );
      request.followRedirects = false;
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(
        const Duration(seconds: 18),
      );
      if (allowMissing && response.statusCode == 404) return null;
      if (response.statusCode != 200) {
        throw HttpException('Open Food Facts HTTP ${response.statusCode}');
      }
      final bytes = <int>[];
      await for (final chunk in response.timeout(const Duration(seconds: 18))) {
        if (bytes.length + chunk.length > 16 * 1024 * 1024) {
          throw const FormatException('Food response too large');
        }
        bytes.addAll(chunk);
      }
      final json = jsonDecode(utf8.decode(bytes));
      if (json is! Map) throw const FormatException('Unexpected food response');
      return json;
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> search(String q, int page) async {
    q = q.trim();
    if (q.isEmpty || q.length > 300 || page < 1) {
      throw const FormatException('Invalid search term/page');
    }
    final body = (await _get('/cgi/search.pl', {
      'search_terms': q,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page': '$page',
      'page_size': '20',
    }))!;
    if (body['products'] is! List) {
      throw const FormatException('Missing products');
    }
    final products = (body['products'] as List)
        .whereType<Map>()
        .map(normalizeOffFood)
        .nonNulls
        .toList();
    return {
      'products': products,
      'count': int.tryParse('${body['count']}') ?? products.length,
      'page': page,
      'page_size': 20,
    };
  }

  Future<Map<String, dynamic>?> lookup(String barcode) async {
    if (!RegExp(r'^\d{4,32}$').hasMatch(barcode)) {
      throw const FormatException('Invalid barcode');
    }
    final body = await _get(
      '/api/v3.6/product/$barcode.json',
      {},
      allowMissing: true,
    );
    if (body == null ||
        body['result']?['id'] == 'product_not_found' ||
        body['status'] == 0) {
      return null;
    }
    final product = body['product'];
    if (product is! Map) throw const FormatException('Missing product');
    return normalizeOffFood({'code': barcode, ...product});
  }
}
