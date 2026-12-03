import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'model.dart';
import 'nutrients.dart';

class FoodApiException implements Exception {
  final String message;
  const FoodApiException(this.message);
  @override
  String toString() => message;
}

class OffProduct {
  final String barcode;
  final String name;
  final String brand;
  final String quantity;
  final String servingLabel;
  final double servingGrams;
  final String imageUrl;
  final String nutriscore;
  final Map<String, double> per100g;

  const OffProduct({
    required this.barcode,
    required this.name,
    this.brand = '',
    this.quantity = '',
    this.servingLabel = '100 g',
    this.servingGrams = 100,
    this.imageUrl = '',
    this.nutriscore = '',
    required this.per100g,
  });

  factory OffProduct.fromJson(Map<String, Object?> json) => OffProduct(
        barcode: asString(json['barcode']),
        name: asString(json['name']),
        brand: asString(json['brand']),
        quantity: asString(json['quantity']),
        servingLabel: asString(json['serving_label'], '100 g'),
        servingGrams: asDouble(json['serving_grams'], 100),
        imageUrl: asString(json['image_url']),
        nutriscore: asString(json['nutriscore']),
        per100g: nutrientsFromJson(json['per_100g'] is Map
            ? json['per_100g']! as Map<String, Object?>
            : <String, Object?>{}),
      );

  Map<String, Object?> toJson() => {
        'barcode': barcode,
        'name': name,
        'brand': brand,
        'quantity': quantity,
        'serving_label': servingLabel,
        'serving_grams': servingGrams,
        'image_url': imageUrl,
        'nutriscore': nutriscore,
        'per_100g': nutrientsToJson(per100g),
      };

  FoodItem toFoodItem() => FoodItem(
        id: newId('off'),
        name: name,
        brand: brand,
        barcode: barcode,
        source: 'off',
        servingLabel: servingLabel,
        servingGrams: servingGrams,
        per100g: per100g,
        createdAt: DateTime.now().toIso8601String(),
      );
}

class FoodSearchResult {
  final String query;
  final int page;
  final int count;
  final int pageCount;
  final List<OffProduct> products;

  const FoodSearchResult({
    required this.query,
    required this.page,
    required this.count,
    required this.pageCount,
    required this.products,
  });

  Map<String, Object?> toJson() => {
        'query': query,
        'page': page,
        'count': count,
        'page_count': pageCount,
        'page_size': 20,
        'products': products.map((p) => p.toJson()).toList(),
      };
}

final Map<String, String> _offNutrientKeys = {
  'kcal': 'energy-kcal',
  'protein_g': 'proteins',
  'carbs_g': 'carbohydrates',
  'fat_g': 'fat',
  'sat_fat_g': 'saturated-fat',
  'sugars_g': 'sugars',
  'fiber_g': 'fiber',
  'salt_g': 'salt',
  'sodium_mg': 'sodium',
  'caffeine_mg': 'caffeine',
  'vitamin_a_ug': 'vitamin-a',
  'vitamin_c_mg': 'vitamin-c',
  'vitamin_d_ug': 'vitamin-d',
  'vitamin_e_mg': 'vitamin-e',
  'vitamin_k_ug': 'vitamin-k',
  'vitamin_b1_mg': 'vitamin-b1',
  'vitamin_b2_mg': 'vitamin-b2',
  'vitamin_b3_mg': 'vitamin-b3',
  'vitamin_b5_mg': 'vitamin-b5',
  'vitamin_b6_mg': 'vitamin-b6',
  'vitamin_b7_ug': 'vitamin-b7',
  'vitamin_b9_ug': 'vitamin-b9',
  'vitamin_b12_ug': 'vitamin-b12',
  'calcium_mg': 'calcium',
  'iron_mg': 'iron',
  'magnesium_mg': 'magnesium',
  'potassium_mg': 'potassium',
  'zinc_mg': 'zinc',
  'selenium_ug': 'selenium',
  'iodine_ug': 'iodine',
  'phosphorus_mg': 'phosphorus',
};

Map<String, double> parseOffNutriments(Map<String, Object?> nutriments) {
  final result = <String, double>{};
  for (final def in nutrients) {
    final offKey = _offNutrientKeys[def.key];
    if (offKey == null) continue;
    final raw = nutriments['${offKey}_100g'] ?? nutriments[offKey];
    final value = switch (raw) {
      num v => v.toDouble(),
      String v => double.tryParse(v),
      _ => null,
    };
    if (value == null || value == 0) continue;
    final unit = asString(nutriments['${offKey}_unit'], 'g').toLowerCase();
    var converted = value;
    if (def.unit == 'kcal' || def.unit == 'g') {
      if (unit == 'mg') converted = value / 1000;
      if (unit == 'µg' || unit == 'ug') converted = value / 1000000;
    } else if (def.unit == 'mg') {
      if (unit == 'g' || unit.isEmpty) converted = value * 1000;
      if (unit == 'µg' || unit == 'ug') converted = value / 1000;
    } else if (def.unit == 'µg') {
      if (unit == 'g' || unit.isEmpty) converted = value * 1000000;
      if (unit == 'mg') converted = value * 1000;
    }
    result[def.key] = (converted * 1e6).round() / 1e6;
  }
  return normalizeNutrients(result);
}

double? _servingGrams(Map<String, Object?> product) {
  final raw = asString(product['serving_size']);
  final match = RegExp(r'([0-9]+(?:[.,][0-9]+)?)\s*(g|ml| Gramm| Milliliter)')
      .firstMatch(raw.toLowerCase());
  if (match != null) {
    return double.tryParse(match.group(1)!.replaceAll(',', '.'));
  }
  final quantity = asString(product['quantity']);
  final qmatch = RegExp(r'([0-9]+(?:[.,][0-9]+)?)\s*(g|ml)\b', caseSensitive: false)
      .firstMatch(quantity);
  if (qmatch != null) {
    return double.tryParse(qmatch.group(1)!.replaceAll(',', '.'));
  }
  return null;
}

OffProduct parseOffProduct(Map<String, Object?> product) {
  final nutriments = product['nutriments'] is Map
      ? product['nutriments']! as Map<String, Object?>
      : <String, Object?>{};
  final barcode = asString(product['code'], asString(product['_id']));
  final quantity = asString(product['quantity']);
  final serving = _servingGrams(product);
  final name = [
    asString(product['product_name_de']),
    asString(product['product_name']),
    asString(product['generic_name']),
  ].where((s) => s.trim().isNotEmpty).firstOrNull?.trim() ?? barcode;
  final brand = [
    asString(product['brands']),
    asString(product['brand_owner']),
  ].where((s) => s.trim().isNotEmpty).firstOrNull?.trim() ?? '';
  return OffProduct(
    barcode: barcode,
    name: name,
    brand: brand,
    quantity: quantity,
    servingLabel: serving == null ? '100 g' : '1 Portion (${serving.toStringAsFixed(0)} g)',
    servingGrams: serving ?? 100,
    imageUrl: asString(product['image_front_url'], asString(product['image_url'])),
    nutriscore: asString(product['nutriscore_grade']),
    per100g: parseOffNutriments(nutriments),
  );
}

class FoodApiClient {
  final String baseUrl;
  final String userAgent;
  final Duration timeout;

  FoodApiClient({
    String? baseUrl,
    String? userAgent,
    this.timeout = const Duration(seconds: 20),
  })  : baseUrl = _normalizeBase(baseUrl ?? defaultFoodBaseUrl),
        userAgent = (userAgent ?? defaultFoodUserAgent).trim().isEmpty
            ? defaultFoodUserAgent
            : userAgent!.trim();

  static String _normalizeBase(String value) {
    final trimmed = value.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  Future<String> _get(String path) async {
    final uri = Uri.parse('$baseUrl$path');
    final client = HttpClient();
    try {
      final request = await client.getUrl(uri).timeout(timeout);
      request.headers.set(HttpHeaders.userAgentHeader, userAgent);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(timeout);
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw FoodApiException(
          'Lebensmitteldienst antwortete mit HTTP ${response.statusCode}.',
        );
      }
      return body;
    } on FoodApiException {
      rethrow;
    } on SocketException catch (e) {
      throw FoodApiException('Lebensmitteldienst nicht erreichbar: ${e.message}');
    } on HttpException catch (e) {
      throw FoodApiException('Ungültige Antwort des Lebensmitteldienstes: ${e.message}');
    } on TimeoutException {
      throw FoodApiException('Zeitüberschreitung beim Lebensmitteldienst.');
    } on HandshakeException catch (e) {
      throw FoodApiException('TLS-Handshake fehlgeschlagen: ${e.message}');
    } finally {
      client.close();
    }
  }

  Future<FoodSearchResult> search(String query, {int page = 1}) async {
    if (query.trim().isEmpty) {
      throw const FoodApiException('Suchbegriff darf nicht leer sein.');
    }
    final effectivePage = page < 1 ? 1 : page;
    final q = Uri.encodeQueryComponent(query.trim());
    final body = await _get(
      '/cgi/search.pl?search_terms=$q&search_simple=1&action=process'
      '&json=1&page=$effectivePage&page_size=20',
    );
    final json = jsonDecode(body) as Map<String, Object?>;
    final products = (json['products'] as List?)
            ?.whereType<Map<String, Object?>>()
            .map(parseOffProduct)
            .toList() ??
        <OffProduct>[];
    return FoodSearchResult(
      query: query.trim(),
      page: effectivePage,
      count: asInt(json['count'], products.length),
      pageCount: asInt(json['page_count'], 1),
      products: products,
    );
  }

  Future<Map<String, Object?>> lookup(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) {
      throw const FoodApiException('Barcode darf nicht leer sein.');
    }
    final body = await _get('/api/v3.6/product/${Uri.encodeComponent(code)}.json');
    final json = jsonDecode(body) as Map<String, Object?>;
    final product = json['product'];
    if (product is! Map<String, Object?> || product.isEmpty) {
      return <String, Object?>{
        'found': false,
        'barcode': code,
        'status': asInt(json['status'], 0),
      };
    }
    return <String, Object?>{
      'found': true,
      'barcode': code,
      'status': asInt(json['status'], 1),
      'product': parseOffProduct(product).toJson(),
    };
  }
}
