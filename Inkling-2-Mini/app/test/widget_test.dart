import 'package:flutter_test/flutter_test.dart';

import 'package:morphhealth/core/app_config.dart';

void main() {
  test('app config has defaults', () {
    final config = AppConfig.fromEnvironment();
    expect(config.foodBaseUrl, isNotEmpty);
    expect(config.foodUserAgent, isNotEmpty);
  });

  test('documented default origin', () {
    expect(AppConfig.fallbackFoodBaseUrl, 'https://world.openfoodfacts.org');
  });
}
