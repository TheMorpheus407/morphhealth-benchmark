import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:morphhealth_core/src/food/off_client.dart';
import 'package:morphhealth_core/src/model/nutrients.dart';
import 'package:morphhealth_core/src/util/errors.dart';
import 'package:test/test.dart';

String _fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  group('Konfiguration', () {
    test('verlangt einen HTTPS-Ursprung', () {
      expect(
        () => OffClient(baseUrl: 'http://example.org', userAgent: 'Test/1.0'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.invalidInput)),
      );
      expect(
        () => OffClient(baseUrl: 'keine-url', userAgent: 'Test/1.0'),
        throwsA(isA<MorphHealthException>()),
      );
    });

    test('normalisiert den Ursprung', () {
      final client = OffClient(
        baseUrl: 'https://example.org/',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(client.baseUrl, 'https://example.org');
      final withPath = OffClient(
        baseUrl: 'https://example.org/off/',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(withPath.baseUrl, 'https://example.org/off');
    });

    test('bereinigt Barcodes', () {
      expect(OffClient.normalizeBarcode(' 3017620422003 '), '3017620422003');
      expect(OffClient.normalizeBarcode('3017-6204-22003'), '3017620422003');
      expect(OffClient.normalizeBarcode('abc'), isNull);
      expect(OffClient.normalizeBarcode('12'), isNull);
      expect(OffClient.normalizeBarcode('1234567890123456789'), isNull);
    });
  });

  group('Suche', () {
    test('verwendet den dokumentierten Vertrag und die Projektion', () async {
      late Uri captured;
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'MorphHealth/1.0 (Test)',
        httpClient: MockClient((request) async {
          captured = request.url;
          expect(request.headers['User-Agent'], 'MorphHealth/1.0 (Test)');
          return http.Response(_fixture('search_oats.json'), 200,
              headers: <String, String>{'content-type': 'application/json'});
        }),
      );
      final result = await client.search('haferflocken', page: 2);
      expect(captured.path, '/cgi/search.pl');
      expect(captured.queryParameters['search_terms'], 'haferflocken');
      expect(captured.queryParameters['search_simple'], '1');
      expect(captured.queryParameters['action'], 'process');
      expect(captured.queryParameters['json'], '1');
      expect(captured.queryParameters['page'], '2');
      expect(captured.queryParameters['page_size'], '20');
      expect(captured.queryParameters['fields'], OffClient.searchFields);
      expect(result.products, hasLength(20));
      expect(result.totalCount, 548);
      expect(result.pageCount, 20);
      expect(result.hasMore, isTrue);
      expect(result.products.first.name, 'Haferflocken');
      expect(result.products.first.per100g![Nutrient.energyKcal], closeTo(372, 1e-6));
      expect(result.origin, 'https://example.org');
    });

    test('lehnt leere Suchbegriffe ab', () async {
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      );
      await expectLater(
        client.search('   '),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.invalidInput)),
      );
    });

    test('meldet Serverfehler nach einem Wiederholungsversuch', () async {
      var calls = 0;
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('boom', 503);
        }),
      );
      await expectLater(
        client.search('milch'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.apiError)),
      );
      expect(calls, 2, reason: 'ein Wiederholungsversuch');
    });

    test('meldet Netzwerkfehler', () async {
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        retries: 0,
        httpClient: MockClient((_) async => throw const SocketExceptionStub()),
      );
      await expectLater(
        client.search('milch'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.networkError)),
      );
    });

    test('lehnt übergroße Antworten ab', () async {
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        maxResponseBytes: 100,
        httpClient: MockClient((_) async => http.Response('x' * 500, 200)),
      );
      await expectLater(
        client.search('milch'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.apiError)),
      );
    });

    test('meldet ungültiges JSON', () async {
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async => http.Response('kein json', 200)),
      );
      await expectLater(
        client.search('milch'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.apiError)),
      );
    });
  });

  group('Produktabruf', () {
    test('ruft den v3.6-Endpunkt mit Projektion auf', () async {
      late Uri captured;
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((request) async {
          captured = request.url;
          return http.Response(_fixture('product_oats.json'), 200);
        }),
      );
      final result = await client.lookup('20003166');
      expect(captured.path, '/api/v3.6/product/20003166.json');
      expect(captured.queryParameters['fields'], OffClient.productFields);
      expect(result.found, isTrue);
      expect(result.product!.per100g![Nutrient.energyKcal], closeTo(372, 1e-6));
      expect(result.status, 'success');
    });

    test('behandelt 404 als „nicht gefunden“', () async {
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async =>
            http.Response(_fixture('product_not_found.json'), 404)),
      );
      final result = await client.lookup('0000000000000');
      expect(result.found, isFalse);
      expect(result.product, isNull);
      expect(result.status, 'failure');
      expect(result.errors, isNotEmpty);
    });

    test('lehnt ungültige Barcodes ohne Anfrage ab', () async {
      var calls = 0;
      final client = OffClient(
        baseUrl: 'https://example.org',
        userAgent: 'Test/1.0',
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        client.lookup('abc'),
        throwsA(isA<MorphHealthException>()
            .having((e) => e.code, 'code', ErrorCodes.invalidInput)),
      );
      expect(calls, 0);
    });
  });
}

class SocketExceptionStub implements Exception {
  const SocketExceptionStub();
}
