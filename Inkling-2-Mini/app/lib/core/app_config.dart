/// Build-/Laufzeit-Konfiguration der App.
///
/// `FOOD_API_BASE_URL` und `FOOD_API_USER_AGENT` werden zur Build-Zeit als
/// `--dart-define` übergeben (build.sh übernimmt sie aus ENVIRONMENT.json).
/// Die Business-Logik erhält sie als Werte; im Fachcode ist kein Origin
/// einkompiliert.
class AppConfig {
  final String foodBaseUrl;
  final String foodUserAgent;

  AppConfig.fromEnvironment()
      : foodBaseUrl = String.fromEnvironment(
            'FOOD_API_BASE_URL',
            defaultValue: 'https://world.openfoodfacts.org',
          ),
        foodUserAgent = String.fromEnvironment(
            'FOOD_API_USER_AGENT',
            defaultValue: 'MorphHealth/1.0-rc3');

  static const fallbackFoodBaseUrl = 'https://world.openfoodfacts.org';
}
