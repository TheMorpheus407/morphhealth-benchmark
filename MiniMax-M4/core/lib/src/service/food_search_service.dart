/// Kombinierte Lebensmittelsuche: lokaler Bestand und Open Food Facts.
library;

import '../food/off_client.dart';
import '../model/food.dart';
import '../model/nutrients.dart';
import '../nutrition/off_normalizer.dart';
import '../util/errors.dart';
import 'nutrition_service.dart';
import 'settings_service.dart';

/// Ergebnis einer kombinierten Suche.
class FoodSearchResult {
  const FoodSearchResult({
    required this.query,
    required this.page,
    required this.local,
    required this.remote,
    required this.onlineUsed,
    required this.onlineAllowed,
    this.onlineSkipReason,
    this.origin,
    this.totalCount = 0,
    this.pageCount = 0,
  });

  final String query;
  final int page;

  /// Treffer im lokalen Bestand (eigene Lebensmittel, Favoriten, übernommene
  /// Produkte).
  final List<FoodItem> local;

  /// Treffer aus Open Food Facts.
  final List<OffProductDraft> remote;

  final bool onlineUsed;

  /// Ob die Online-Suche grundsätzlich erlaubt ist (Einstellung und Client).
  final bool onlineAllowed;

  /// Grund, warum die Online-Suche ausgelassen wurde.
  final String? onlineSkipReason;

  final String? origin;
  final int totalCount;
  final int pageCount;

  bool get hasMore => page < pageCount;

  Map<String, Object?> toJson() => <String, Object?>{
        'query': query,
        'page': page,
        'online_used': onlineUsed,
        'online_allowed': onlineAllowed,
        if (onlineSkipReason != null) 'online_skipped': onlineSkipReason,
        if (origin != null) 'origin': origin,
        'total_count': totalCount,
        'page_count': pageCount,
        'local': local
            .map((food) => <String, Object?>{
                  'id': food.id,
                  'name': food.name,
                  if (food.brand != null) 'brand': food.brand,
                  if (food.barcode != null) 'barcode': food.barcode,
                  'source': food.source.key,
                  'is_favorite': food.isFavorite,
                  'basis': food.primaryBasisLabel,
                  'nutrients': food.primaryBasis?.toJson() ?? const <String, double>{},
                })
            .toList(growable: false),
        'remote': remote.map(offDraftToJson).toList(growable: false),
      };
}

class FoodSearchService {
  FoodSearchService({
    required NutritionService nutrition,
    required SettingsService settings,
    OffClient? client,
  })  : _nutrition = nutrition,
        _settings = settings,
        _client = client;

  final NutritionService _nutrition;
  final SettingsService _settings;
  final OffClient? _client;

  /// Ob ein Online-Client konfiguriert ist.
  bool get onlineConfigured => _client != null;

  /// Ob die Online-Suche verwendet werden darf.
  bool get onlineAllowed => _client != null && _settings.settings.onlineSearchEnabled;

  /// Sucht lokal und – falls erlaubt – bei Open Food Facts.
  Future<FoodSearchResult> search(String query, {int page = 1}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw MorphHealthException(
        ErrorCodes.invalidInput,
        'Der Suchbegriff darf nicht leer sein.',
      );
    }
    final local = _nutrition.searchLocalFoods(trimmed);
    if (!onlineAllowed) {
      return FoodSearchResult(
        query: trimmed,
        page: page,
        local: local,
        remote: const <OffProductDraft>[],
        onlineUsed: false,
        onlineAllowed: false,
        onlineSkipReason: _client == null ? 'not_configured' : 'disabled_by_setting',
      );
    }
    final response = await _client!.search(trimmed, page: page);
    return FoodSearchResult(
      query: trimmed,
      page: response.page,
      local: local,
      remote: response.products,
      onlineUsed: true,
      onlineAllowed: true,
      origin: response.origin,
      totalCount: response.totalCount,
      pageCount: response.pageCount,
    );
  }

  /// Ruft ein Produkt über den Barcode ab.
  Future<OffProductResponse> lookup(String barcode) async {
    if (!onlineAllowed) {
      throw MorphHealthException(
        ErrorCodes.onlineDisabled,
        _client == null
            ? 'Es ist kein Ursprung für die Lebensmittel-API konfiguriert.'
            : 'Die Online-Lebensmittelsuche ist in den Einstellungen deaktiviert.',
      );
    }
    return _client!.lookup(barcode);
  }

  /// Übernimmt ein Produkt aus einer Suchantwort in den lokalen Bestand.
  ///
  /// Wenn der Barcode bekannt ist, wird das Produkt noch einmal über den
  /// Produktabruf geladen, damit die strukturierten Angaben (Bezugsgröße,
  /// Zubereitung) maßgeblich sind.
  Future<FoodItem> adopt(OffProductDraft draft, {bool favorite = false}) async {
    var effective = draft;
    if (draft.barcode != null && onlineAllowed) {
      try {
        final response = await _client!.lookup(draft.barcode!);
        if (response.found && response.product != null) {
          effective = response.product!;
        }
      } on MorphHealthException {
        // Der Suchtreffer wird verwendet, wenn der Abruf fehlschlägt.
      }
    }
    return _nutrition.adoptOffProduct(effective, favorite: favorite);
  }
}
