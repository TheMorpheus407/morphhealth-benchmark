/// Configuration for the read-only Open Food Facts API connection (P08).
///
/// Production builds default to `https://world.openfoodfacts.org`.
/// Build scripts can supply `MORPHHEALTH_FOOD_BASE_URL` and
/// `MORPHHEALTH_FOOD_USER_AGENT` via `--dart-define` (e.g. from
/// `ENVIRONMENT.json`) without modifying domain logic.
class FoodApiConfig {
  const FoodApiConfig({
    required this.baseUrl,
    required this.userAgent,
  });

  static const String productionDefaultBaseUrl =
      'https://world.openfoodfacts.org';
  static const String productionDefaultUserAgent =
      'MorphHealth/1.0-rc3 (Android; local)';

  static const String _compiledBaseUrl = String.fromEnvironment(
    'MORPHHEALTH_FOOD_BASE_URL',
    defaultValue: productionDefaultBaseUrl,
  );

  static const String _compiledUserAgent = String.fromEnvironment(
    'MORPHHEALTH_FOOD_USER_AGENT',
    defaultValue: productionDefaultUserAgent,
  );

  static FoodApiConfig fromEnvironment({
    String? baseUrlOverride,
    String? userAgentOverride,
  }) {
    final rawBase = (baseUrlOverride != null && baseUrlOverride.trim().isNotEmpty)
        ? baseUrlOverride.trim()
        : _compiledBaseUrl.trim();
    final rawUa =
        (userAgentOverride != null && userAgentOverride.trim().isNotEmpty)
            ? userAgentOverride.trim()
            : _compiledUserAgent.trim();

    return FoodApiConfig(
      baseUrl: normalizeOrigin(rawBase),
      userAgent: rawUa.isEmpty ? productionDefaultUserAgent : rawUa,
    );
  }

  final String baseUrl;
  final String userAgent;

  static String normalizeOrigin(String origin) {
    var trimmed = origin.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw ArgumentError.value(
        origin,
        'origin',
        'Food API base URL must be a valid HTTPS origin',
      );
    }
    return trimmed;
  }

  FoodApiConfig copyWith({String? baseUrl, String? userAgent}) {
    return FoodApiConfig(
      baseUrl: baseUrl != null ? normalizeOrigin(baseUrl) : this.baseUrl,
      userAgent: userAgent ?? this.userAgent,
    );
  }
}
