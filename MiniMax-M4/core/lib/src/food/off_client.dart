/// Lesender Client für den Open-Food-Facts-Datenvertrag.
///
/// Verwendet werden ausschließlich die beiden dokumentierten Einstiegspunkte:
///
/// ```text
/// GET {base}/api/v3.6/product/{barcode}.json
/// GET {base}/cgi/search.pl?search_terms={q}&search_simple=1&action=process&json=1&page={p}&page_size=20
/// ```
///
/// Ergänzt werden Feldprojektionen (`fields=`), die der Vertrag erlaubt. Es
/// werden keine schreibenden Anfragen gestellt und keine Bilder geladen.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../model/nutrients.dart';
import '../nutrition/off_normalizer.dart';
import '../util/errors.dart';
import '../util/json.dart';

/// Antwort der Lebensmittelsuche.
class OffSearchResponse {
  const OffSearchResponse({
    required this.query,
    required this.page,
    required this.pageSize,
    required this.totalCount,
    required this.pageCount,
    required this.products,
    required this.origin,
    required this.rawProductCount,
  });

  final String query;
  final int page;
  final int pageSize;

  /// Gesamtzahl der Treffer laut Antwort.
  final int totalCount;

  /// Anzahl der verfügbaren Seiten laut Antwort.
  final int pageCount;

  /// Verwertbare Produkte der Seite.
  final List<OffProductDraft> products;

  /// Ursprung, gegen den die Anfrage lief.
  final String origin;

  /// Anzahl der Produkte in der Rohantwort (vor der Normalisierung).
  final int rawProductCount;

  bool get hasMore => page < pageCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'query': query,
        'page': page,
        'page_size': pageSize,
        'total_count': totalCount,
        'page_count': pageCount,
        'origin': origin,
        'products': products.map((p) => offDraftToJson(p)).toList(growable: false),
      };
}

/// Antwort des Produktabrufs.
class OffProductResponse {
  const OffProductResponse({
    required this.barcode,
    required this.found,
    required this.origin,
    this.product,
    this.status,
    this.resultId,
    this.errors = const <String>[],
  });

  final String barcode;
  final bool found;
  final String origin;
  final OffProductDraft? product;
  final String? status;
  final String? resultId;
  final List<String> errors;

  Map<String, Object?> toJson() => <String, Object?>{
        'barcode': barcode,
        'found': found,
        'origin': origin,
        if (status != null) 'status': status,
        if (resultId != null) 'result': resultId,
        if (errors.isNotEmpty) 'errors': errors,
        if (product != null) 'product': offDraftToJson(product!),
      };
}

/// JSON-Darstellung eines normalisierten Produkts.
Map<String, Object?> offDraftToJson(OffProductDraft draft) => <String, Object?>{
      if (draft.barcode != null) 'barcode': draft.barcode,
      'name': draft.name,
      if (draft.names.length > 1) 'names': draft.names,
      if (draft.brand != null) 'brand': draft.brand,
      if (draft.per100g != null) 'per_100g': draft.per100g!.toJson(),
      if (draft.per100ml != null) 'per_100ml': draft.per100ml!.toJson(),
      if (draft.perPortion != null) 'per_portion': draft.perPortion!.toJson(),
      if (draft.portionGrams != null) 'portion_grams': draft.portionGrams,
      if (draft.portionMilliliters != null) 'portion_ml': draft.portionMilliliters,
      if (draft.portionLabel != null) 'portion_label': draft.portionLabel,
      if (draft.valueNotes.isNotEmpty) 'value_notes': draft.valueNotes,
      'normalization': draft.stats,
    };

class OffClient {
  OffClient({
    required String baseUrl,
    required this.userAgent,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
    this.locale = 'de',
    this.maxResponseBytes = 8 * 1024 * 1024,
    this.retries = 1,
  })  : _client = httpClient ?? http.Client(),
        _ownsClient = httpClient == null,
        baseUrl = _normalizeBaseUrl(baseUrl);

  /// Standard-Ursprung einer normalen Produktinstallation.
  static const String defaultBaseUrl = 'https://world.openfoodfacts.org';

  /// Seitengröße des Vertrags.
  static const int pageSize = 20;

  /// Feldprojektion der Suche.
  static const String searchFields =
      'code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,'
      'generic_name_en,brands,nutriments,nutrition_data_per,serving_size,serving_quantity,'
      'serving_quantity_unit,quantity,lang,lc';

  /// Feldprojektion des Produktabrufs.
  static const String productFields =
      'code,product_name,product_name_de,product_name_en,generic_name,generic_name_de,'
      'generic_name_en,brands,nutrition,nutrition_data_per,serving_size,serving_quantity,'
      'serving_quantity_unit,quantity,lang,lc';

  static const String _searchPath = '/cgi/search.pl';
  static const String _productPath = '/api/v3.6/product';

  /// Ursprung (Schema, Host, optionaler Pfadpräfix) ohne abschließenden Slash.
  final String baseUrl;

  /// Wert des `User-Agent`-Headers.
  final String userAgent;

  final Duration timeout;
  final String locale;
  final int maxResponseBytes;

  /// Anzahl der Wiederholungsversuche bei Netzwerk- und Serverfehlern.
  final int retries;

  final http.Client _client;
  final bool _ownsClient;

  void close() {
    if (_ownsClient) _client.close();
  }

  /// Sucht Produkte nach [query].
  Future<OffSearchResponse> search(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Suchbegriff darf nicht leer sein.',
      );
    }
    if (trimmed.length > 200) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Suchbegriff ist zu lang (maximal 200 Zeichen).',
      );
    }
    final targetPage = page < 1 ? 1 : page;
    final uri = Uri.parse('$baseUrl$_searchPath').replace(queryParameters: <String, String>{
      'search_terms': trimmed,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'page': '$targetPage',
      'page_size': '$pageSize',
      'fields': searchFields,
    });
    final json = await _getJson(uri, what: 'Lebensmittelsuche');
    final products = readList(json['products']) ?? const <Object?>[];
    final drafts = <OffProductDraft>[];
    for (final entry in products) {
      final map = readMap(entry);
      if (map == null) continue;
      final draft = OffNormalizer.normalize(map, locale: locale);
      if (draft != null) drafts.add(draft);
    }
    return OffSearchResponse(
      query: trimmed,
      page: readInt(json['page']) ?? targetPage,
      pageSize: readInt(json['page_size']) ?? pageSize,
      totalCount: readInt(json['count']) ?? drafts.length,
      pageCount: readInt(json['page_count']) ?? 0,
      products: drafts,
      origin: baseUrl,
      rawProductCount: products.length,
    );
  }

  /// Ruft ein Produkt über den Barcode ab.
  Future<OffProductResponse> lookup(String barcode) async {
    final normalized = normalizeBarcode(barcode);
    if (normalized == null) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Ungültiger Barcode "$barcode": erwartet werden 4 bis 18 Ziffern.',
        details: <String, Object?>{'barcode': barcode},
      );
    }
    final uri = Uri.parse('$baseUrl$_productPath/$normalized.json').replace(
      queryParameters: <String, String>{'fields': productFields},
    );
    final response = await _send(uri, what: 'Produktabruf');
    Map<String, Object?>? json;
    try {
      json = readMap(jsonDecode(utf8.decode(response.bodyBytes)));
    } catch (_) {
      json = null;
    }
    if (response.statusCode == 404 || (json != null && json['status'] == 'failure')) {
      final result = readMap(json?['result']);
      final errors = <String>[];
      for (final entry in readList(json?['errors']) ?? const <Object?>[]) {
        final message = readMap(readMap(entry)?['message']);
        final id = readString(message?['id']);
        if (id != null) errors.add(id);
      }
      return OffProductResponse(
        barcode: normalized,
        found: false,
        origin: baseUrl,
        status: readString(json?['status']),
        resultId: readString(result?['id']),
        errors: errors,
      );
    }
    if (response.statusCode != 200) {
      throw MorphHealthException(
        ErrorCodes.apiError,
        'Der Produktabruf lieferte HTTP ${response.statusCode}.',
        details: <String, Object?>{'status': response.statusCode, 'origin': baseUrl},
      );
    }
    if (json == null) {
      throw MorphHealthException(
        ErrorCodes.apiError,
        'Die Antwort des Produktabrufs war kein gültiges JSON.',
      );
    }
    final product = readMap(json['product']);
    final draft = product == null ? null : OffNormalizer.normalize(product, locale: locale);
    return OffProductResponse(
      barcode: normalized,
      found: draft != null,
      origin: baseUrl,
      product: draft,
      status: readString(json['status']),
      resultId: readString(readMap(json['result'])?['id']),
    );
  }

  /// Bereinigt einen Barcode. Gibt `null` zurück, wenn er unbrauchbar ist.
  static String? normalizeBarcode(String input) {
    final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 4 || digits.length > 18) return null;
    return digits;
  }

  Future<Map<String, Object?>> _getJson(Uri uri, {required String what}) async {
    final response = await _send(uri, what: what);
    if (response.statusCode != 200) {
      throw MorphHealthException(
        ErrorCodes.apiError,
        '$what lieferte HTTP ${response.statusCode}.',
        details: <String, Object?>{'status': response.statusCode, 'origin': baseUrl},
      );
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final map = readMap(decoded);
      if (map == null) {
        throw const FormatException('kein JSON-Objekt');
      }
      return map;
    } on FormatException catch (error) {
      throw MorphHealthException(
        ErrorCodes.apiError,
        'Die Antwort der $what war kein gültiges JSON: ${error.message}',
      );
    }
  }

  Future<http.Response> _send(Uri uri, {required String what}) async {
    http.Response? lastResponse;
    Object? lastError;
    for (var attempt = 0; attempt <= retries; attempt++) {
      try {
        final request = http.Request('GET', uri)
          ..headers['User-Agent'] = userAgent
          ..headers['Accept'] = 'application/json'
          ..headers['Accept-Language'] = locale
          ..followRedirects = true;
        final streamed = await _client.send(request).timeout(timeout);
        final bytes = await _readLimited(streamed, what: what);
        lastResponse = http.Response.bytes(
          bytes,
          streamed.statusCode,
          headers: streamed.headers,
          reasonPhrase: streamed.reasonPhrase,
          request: request,
        );
        if (lastResponse.statusCode < 500 || attempt == retries) {
          return lastResponse;
        }
      } on MorphHealthException {
        rethrow;
      } catch (error) {
        lastError = error;
        if (attempt == retries) break;
      }
    }
    if (lastResponse != null) return lastResponse;
    throw MorphHealthException(
      ErrorCodes.networkError,
      '$what ist fehlgeschlagen: ${lastError ?? 'unbekannter Fehler'}',
      details: <String, Object?>{'origin': baseUrl},
    );
  }

  Future<Uint8List> _readLimited(http.StreamedResponse response, {required String what}) async {
    final declared = int.tryParse(response.headers['content-length'] ?? '');
    if (declared != null && declared > maxResponseBytes) {
      throw MorphHealthException(
        ErrorCodes.apiError,
        'Die Antwort der $what ist zu groß ($declared Byte).',
      );
    }
    final chunks = <int>[];
    await for (final chunk in response.stream) {
      chunks.addAll(chunk);
      if (chunks.length > maxResponseBytes) {
        throw MorphHealthException(
          ErrorCodes.apiError,
          'Die Antwort der $what überschreitet $maxResponseBytes Byte.',
        );
      }
    }
    return Uint8List.fromList(chunks);
  }

  static String _normalizeBaseUrl(String value) {
    final trimmed = value.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Ungültiger Ursprung der Lebensmittel-API: "$value".',
      );
    }
    if (uri.scheme != 'https') {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Ursprung der Lebensmittel-API muss HTTPS verwenden '
            '(erhalten: "${uri.scheme}").',
      );
    }
    if (uri.hasQuery || uri.hasFragment) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Ursprung der Lebensmittel-API darf keine Abfrage enthalten.',
      );
    }
    final path = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return uri.replace(path: path, query: null, fragment: null).toString();
  }
}
