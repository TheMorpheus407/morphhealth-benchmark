import 'dart:convert';

import 'package:http/http.dart' as http;

import 'nutrition.dart';

/// Ergebnis der Lebensmittelsuche / des Produktabrufs (normalisiert).
class FoodProduct {
  final String? barcode;
  final String name;
  final String? brand;
  final String? imageUrl;
  final NutrientValues per100g;
  final double? servingSize;
  final String? servingUnit; // 'g' | 'ml'
  final String? sourceUrl;

  FoodProduct({
    this.barcode,
    required this.name,
    this.brand,
    this.imageUrl,
    required this.per100g,
    this.servingSize,
    this.servingUnit,
    this.sourceUrl,
  });

  bool get hasNutrition => !per100g.isEmpty;

  Map<String, dynamic> toJson() => {
        if (barcode != null) 'barcode': barcode,
        'name': name,
        if (brand != null) 'brand': brand,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'per100g': per100g.toJson(),
        if (servingSize != null) 'servingSize': servingSize,
        if (servingUnit != null) 'servingUnit': servingUnit,
        if (sourceUrl != null) 'sourceUrl': sourceUrl,
      };
}

class FoodApiException implements Exception {
  final String message;
  final int? statusCode;

  FoodApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Anbindung an die lesende Open-Food-Facts-API (Nur Lesezugriff).
/// Basis und User-Agent kommen aus der Konfiguration, nicht aus
/// Hardkodierung im Fachcode.
class FoodRepository {
  final String baseUrl;
  final String userAgent;
  final http.Client? client;
  final Duration timeout;

  FoodRepository({
    required this.baseUrl,
    required this.userAgent,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : client = client ?? http.Client();

  String get _root => baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final uri = Uri.parse('$_root$path');
    if (query == null) return uri;
    final map = <String, String>{};
    query.forEach((k, v) => map[k] = v.toString());
    return uri.replace(queryParameters: map);
  }

  Map<String, String> get _headers => {
        'User-Agent': userAgent,
        'Accept': 'application/json',
      };

  Future<http.Response> _get(String path, [Map<String, dynamic>? query]) async {
    final uri = _uri(path, query);
    final response = await (client ?? http.Client()).get(uri, headers: _headers).timeout(timeout);
    if (response.statusCode == 404) {
      throw FoodApiException('Nicht gefunden (404).', 404);
    }
    if (response.statusCode >= 400) {
      throw FoodApiException('HTTP-Status ${response.statusCode}.', response.statusCode);
    }
    return response;
  }

  /// Sucht Lebensmittel nach Namen. Seite 1-basiert.
  /// Fragt Open Food Facts (/cgi/search.pl) ab; Ergebnis lokal normalisiert.
  Future<List<FoodProduct>> search(String query, {int page = 1, int pageSize = 20}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];
    final response = await _get('/cgi/search.pl', {
      'search_terms': trimmed,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page': page,
      'page_size': pageSize,
    });
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    final products = (json['products'] as List?) ?? [];
    return products
        .whereType<Map<String, dynamic>>()
        .map((p) => normalizeProduct(p))
        .whereType<FoodProduct>()
        .toList();
  }

  Future<FoodProduct> lookup(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) throw FoodApiException('Keine Barcode-Nummer angegeben.');
    final response = await _get('/api/v3.6/product/$trimmed.json');
    final json = jsonDecode(response.body) as Map<String, dynamic>;
    if (json['status'] != 'success') {
      throw FoodApiException('Produkt nicht gefunden (Status: ${json['status']}).', 404);
    }
    final product = json['product'] as Map<String, dynamic>?;
    if (product == null) {
      throw FoodApiException('Kein Produkt im Antwortobjekt.', 404);
    }
    final food = normalizeProduct(product);
    if (food == null) {
      throw FoodApiException('Produkt ohne Name.', 404);
    }
    return food;
  }

  /// Normalisiert ein OFF-Produkt (/api/v3.6 oder search.pl).
  /// Liefert null, wenn keine belastbare Produktkarte entsteht.
  static FoodProduct? normalizeProduct(Map<String, dynamic> json) {
    final barcode = (json['code'] as String?)?.trim().isNotEmpty == true ? json['code'] as String : null;
    final name = _productName(json);
    if (name == null || name.isEmpty) return null;
    final brand = (json['brands'] as String?)?.trim().isNotEmpty == true ? json['brands'] as String : null;
    final per100g = _parseNutriments(json);
    final parsed = parseServingSize(json['serving_size'] as String?);
    double? resolvedServingSize = parsed.$1;
    String? resolvedServingUnit = parsed.$2;
    final qty = (json['serving_quantity'] as num?)?.toDouble();
    final qtyUnit = (json['serving_quantity_unit'] as String?)?.toLowerCase();
    if (resolvedServingSize == null && qty != null && (qtyUnit == 'g' || qtyUnit == 'ml')) {
      resolvedServingSize = qty;
      resolvedServingUnit = qtyUnit;
    }
    final imageUrl = _imageUrl(json);
    final sourceUrl = barcode == null ? null : 'https://world.openfoodfacts.org/product/$barcode';

    return FoodProduct(
      barcode: barcode,
      name: name,
      brand: brand,
      imageUrl: imageUrl,
      per100g: per100g,
      servingSize: resolvedServingSize,
      servingUnit: resolvedServingUnit,
      sourceUrl: sourceUrl,
    );
  }

  static String? _productName(Map<String, dynamic> json) {
    final candidates = [
      json['product_name_de'],
      json['product_name'],
      json['generic_name_de'],
      json['generic_name'],
    ];
    for (final c in candidates) {
      if (c is String && c.trim().isNotEmpty) return c.trim();
    }
    return null;
  }

  static String? _imageUrl(Map<String, dynamic> json) {
    final thumb = json['image_front_thumb_url'] as String?;
    if (thumb != null && thumb.trim().isNotEmpty) return thumb;
    final url = json['image_url'] as String?;
    if (url != null && url.trim().isNotEmpty) return url;
    return null;
  }

  static (double? size, String? unit) parseServingSize(String? raw) {
    if (raw == null) return (null, null);
    final lower = raw.toLowerCase().trim();
    if (lower.isEmpty) return (null, null);
    final match = RegExp(r'([0-9]+(?:[.,][0-9]+)?)\s*(g|ml)').firstMatch(lower);
    if (match == null) return (null, null);
    final size = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    return (size, match.group(2)!);
  }

  /// Baut die Normalisierung der Nährwerte aus OFF-Feldern.
  /// Liest zuerst `nutrition.aggregated_set.nutrients` (v3.6), sonst das
  /// flache `nutriments`-Objekt (search.pl).
  static NutrientValues _parseNutriments(Map<String, dynamic> json) {
    final flat = <String, double?>{};

    // 1) v3.6 product response: nutrition.aggregated_set.nutrients
    final nutrition = json['nutrition'] as Map<String, dynamic>?;
    final aggregated = nutrition?['aggregated_set'] as Map<String, dynamic>?;
    final nutrients = aggregated?['nutrients'] as Map<String, dynamic>?;
    if (nutrients != null && nutrients.isNotEmpty) {
      nutrients.forEach((key, value) {
        final v = _nutrientValuePerHundred(value);
        if (v == null) return;
        if (key == 'energy-kcal') {
          flat['energyKcal'] = v;
        } else if (key == 'energy-kj' || key == 'energy') {
          flat['energyKcal'] = flat['energyKcal'] ?? (v / 4.184);
        } else {
          final nutrient = _mapNutritionKey(key);
          if (nutrient != null) flat[nutrient] = v;
        }
      });
    }

    // 2) flache `nutriments`-Tabelle (search.pl & v3.6)
    final nutriments = json['nutriments'] as Map<String, dynamic>?;
    if (nutriments != null) {
      nutriments.forEach((rawKey, rawValue) {
        if (!rawKey.endsWith('_100g')) return; // Erwartungsformat: '<name>_100g'
        final rawName = rawKey.substring(0, rawKey.length - 5); // '_100g' ist 5 Zeichen
        final v = _num(rawValue);
        if (v == null) return;
        if (rawName == 'energy-kcal') {
          flat['energyKcal'] = flat['energyKcal'] ?? v;
        } else if (rawName == 'energy-kj' || rawName == 'energy') {
          flat['energyKcal'] = flat['energyKcal'] ?? (v / 4.184);
        } else {
          final nutrient = _mapNutritionKey(rawName);
          if (nutrient != null) flat[nutrient] = flat[nutrient] ?? v;
        }
      });
    }

    return NutrientValues(flat);
  }

  static double? _num(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw.replaceAll(',', '.'));
    return null;
  }

  static double? _nutrientValuePerHundred(dynamic value) {
    if (value == null) return null;
    if (value is Map<String, dynamic>) {
      final v = value['value'];
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v.replaceAll(',', '.'));
      return null;
    }
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.replaceAll(',', '.'));
    return null;
  }

  /// Übersetzung von OFF-Nährstoffnamen auf eigene Schlüssel.
  static String? _mapNutritionKey(String offKey) {
    const map = {
      'proteins': 'protein',
      'carbohydrates': 'carbs',
      'fat': 'fat',
      'saturated-fat': 'satFat',
      'sugars': 'sugars',
      'fiber': 'fiber',
      'salt': 'salt',
      'sodium': 'sodium',
      'caffeine': 'caffeine',
      'vitamin-a': 'vitaminA',
      'vitamin-c': 'vitaminC',
      'vitamin-d': 'vitaminD',
      'vitamin-e': 'vitaminE',
      'vitamin-k': 'vitaminK',
      'vitamin-b1': 'b1',
      'vitamin-b2': 'b2',
      'vitamin-pp': 'b3',
      'niacin': 'b3',
      'pantothenic-acid': 'b5',
      'vitamin-b6': 'b6',
      'biotin': 'b7',
      'vitamin-b9': 'b9',
      'folates': 'b9',
      'vitamin-b12': 'b12',
      'calcium': 'calcium',
      'iron': 'iron',
      'magnesium': 'magnesium',
      'potassium': 'potassium',
      'zinc': 'zinc',
      'selenium': 'selenium',
      'iodine': 'iodine',
      'phosphorus': 'phosphorus',
    };
    return map[offKey];
  }
}
