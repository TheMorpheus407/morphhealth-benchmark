import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../errors.dart';
import '../widgets/common.dart';
import '../widgets/food_tiles.dart';
import 'entry_editor_screen.dart';
import 'food_detail_screen.dart';
import 'food_editor_screen.dart';
import 'settings_screen.dart';

/// Lebensmittelsuche: lokaler Bestand, Open Food Facts und Barcode-Abruf.
///
/// Im Auswahlmodus gibt der Bildschirm das gewählte Lebensmittel zurück.
class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({
    super.key,
    required this.controller,
    required this.date,
    this.meal,
    this.pickOnly = false,
  });

  final AppController controller;
  final LocalDate date;
  final MealType? meal;
  final bool pickOnly;

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final TextEditingController _query = TextEditingController();
  final TextEditingController _barcode = TextEditingController();

  List<FoodItem> _localResults = const <FoodItem>[];
  List<OffProductDraft> _remoteResults = const <OffProductDraft>[];
  bool _loading = false;
  bool _adopting = false;
  bool _searched = false;
  String? _error;
  int _page = 1;
  int _pageCount = 0;
  int _totalCount = 0;

  OffProductResponse? _lookupResult;
  bool _lookupLoading = false;
  String? _lookupError;

  @override
  void dispose() {
    _query.dispose();
    _barcode.dispose();
    super.dispose();
  }

  Future<void> _search({int page = 1}) async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result =
          await widget.controller.app.foodSearch.search(query, page: page);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = true;
        _page = result.page;
        _pageCount = result.pageCount;
        _totalCount = result.totalCount;
        _localResults = result.local;
        _remoteResults = page == 1
            ? result.remote
            : <OffProductDraft>[..._remoteResults, ...result.remote];
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = true;
        _error = describeError(context, error);
      });
    }
  }

  Future<void> _lookup() async {
    final l10n = AppLocalizations.of(context);
    final code = _barcode.text.trim();
    if (OffClient.normalizeBarcode(code) == null) {
      setState(() => _lookupError = l10n.foodSearchBarcodeInvalid);
      return;
    }
    setState(() {
      _lookupLoading = true;
      _lookupError = null;
      _lookupResult = null;
    });
    try {
      final response = await widget.controller.app.foodSearch.lookup(code);
      if (!mounted) return;
      setState(() {
        _lookupLoading = false;
        _lookupResult = response;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _lookupLoading = false;
        _lookupError = describeError(context, error);
      });
    }
  }

  Future<void> _adopt(OffProductDraft draft) async {
    if (_adopting) return;
    setState(() => _adopting = true);
    try {
      final food = await widget.controller.app.foodSearch.adopt(draft);
      if (!mounted) return;
      setState(() => _adopting = false);
      await _openFood(food);
    } catch (error) {
      if (!mounted) return;
      setState(() => _adopting = false);
      await showErrorDialog(context, error);
    }
  }

  Future<void> _openFood(FoodItem food) async {
    final navigator = Navigator.of(context);
    if (widget.pickOnly) {
      navigator.pop(food);
      return;
    }
    await navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntryEditorScreen(
          controller: widget.controller,
          date: widget.date,
          meal: widget.meal,
          food: food,
        ),
      ),
    );
    if (mounted) {
      navigator.pop();
    }
  }

  void _openDetails(FoodItem food) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailScreen(
          controller: widget.controller,
          foodId: food.id,
          date: widget.date,
          meal: widget.meal,
        ),
      ),
    );
  }

  void _showDraftDetails(OffProductDraft draft) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.8,
        child: DraftDetailsSheet(draft: draft),
      ),
    );
  }

  Future<void> _toggleFavorite(FoodItem food) async {
    try {
      await widget.controller.app.nutrition.setFavorite(
        food.id,
        !food.isFavorite,
      );
    } catch (error) {
      if (mounted) {
        await showErrorDialog(context, error);
      }
    }
  }

  List<FoodItem> _recentFoods() {
    final nutrition = widget.controller.app.nutrition;
    final entries =
        widget.controller.app.store.ofKind<DiaryEntry>(RecordKind.diary);
    final seen = <String>{};
    final result = <FoodItem>[];
    for (var index = entries.length - 1; index >= 0 && result.length < 8; index--) {
      final id = entries[index].foodId;
      if (!seen.add(id)) continue;
      final food = nutrition.foodById(id);
      if (food != null) result.add(food);
    }
    return result;
  }

  Widget _localTile(FoodItem food) => LocalFoodTile(
        food: food,
        onOpen: () => _openFood(food),
        onDetails: () => _openDetails(food),
        onToggleFavorite: () => _toggleFavorite(food),
      );

  /// Zeigt den aktuellen Stand eines gespeicherten Lebensmittels.
  ///
  /// Die Trefferliste stammt aus der letzten Suche. Favoritenstatus, Änderungen
  /// und Löschungen werden deshalb über die Kennung neu aufgelöst, damit die
  /// Liste nach einer Speicheraktion sofort stimmt.
  Widget _liveTile(String id) {
    final food = widget.controller.app.nutrition.foodById(id);
    return food == null ? const SizedBox.shrink() : _localTile(food);
  }

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 4),
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      );

  Widget _searchTab(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final onlineAllowed = widget.controller.onlineAllowed;
    final nutrition = widget.controller.app.nutrition;
    final hasResults = _localResults.isNotEmpty || _remoteResults.isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _query,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  labelText: l10n.foodSearchHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.commonClear,
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            setState(() {
                              _query.clear();
                              _searched = false;
                              _localResults = const <FoodItem>[];
                              _remoteResults = const <OffProductDraft>[];
                              _error = null;
                            });
                          },
                        ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: l10n.foodSearchAction,
              icon: const Icon(Icons.search),
              onPressed: _loading ? null : _search,
            ),
          ],
        ),
        if (_loading) ...<Widget>[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (_adopting) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              const SizedBox(width: 12),
              Text(l10n.foodSearchAdopting),
            ],
          ),
        ],
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
        if (!onlineAllowed) ...<Widget>[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.foodSearchOnlineDisabled,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.foodSearchOnlineDisabledHint,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SettingsScreen(controller: widget.controller),
                        ),
                      );
                    },
                    child: Text(l10n.navSettings),
                  ),
                ],
              ),
            ),
          ),
        ],
        if (!_searched) ...<Widget>[
          if (nutrition.favorites().isNotEmpty) ...<Widget>[
            _sectionTitle(l10n.foodSearchFavorites),
            ...nutrition.favorites().take(10).map(_localTile),
          ],
          if (_recentFoods().isNotEmpty) ...<Widget>[
            _sectionTitle(l10n.foodSearchRecent),
            ..._recentFoods().map(_localTile),
          ],
          _sectionTitle(l10n.foodSearchCustom),
          if (nutrition.customFoods().isEmpty)
            EmptyHint(text: l10n.foodSearchEmptyHint)
          else
            ...nutrition.customFoods().take(10).map(_localTile),
        ] else ...<Widget>[
          if (_localResults.isNotEmpty) ...<Widget>[
            _sectionTitle(l10n.foodSearchLocal),
            ..._localResults.map((food) => _liveTile(food.id)),
          ],
          if (_remoteResults.isNotEmpty) ...<Widget>[
            _sectionTitle(
              '${l10n.foodSearchRemote} · ${_totalCount == 1
                      ? l10n.foodSearchTotalOne
                      : l10n.foodSearchTotal(_totalCount.toString())}',
            ),
            ..._remoteResults.map(
              (draft) => RemoteFoodTile(
                draft: draft,
                onOpen: () => _adopt(draft),
                onDetails: () => _showDraftDetails(draft),
              ),
            ),
            if (_page < _pageCount)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.expand_more),
                  label: Text(
                    '${l10n.foodSearchLoadMore} · ${l10n.foodSearchPage(
                          _page.toString(),
                          _pageCount.toString(),
                        )}',
                  ),
                  onPressed: _loading
                      ? null
                      : () => _search(page: _page + 1),
                ),
              ),
          ],
          if (!hasResults && !_loading && _error == null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: EmptyHint(text: l10n.foodSearchNoResults),
            ),
        ],
      ],
    );
  }

  Widget _barcodeTab(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final response = _lookupResult;
    final product = response?.product;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        TextField(
          controller: _barcode,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _lookup(),
          decoration: InputDecoration(
            labelText: l10n.foodSearchBarcodeHint,
            prefixIcon: const Icon(Icons.qr_code),
            errorText: _lookupError,
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          icon: const Icon(Icons.cloud_download_outlined),
          label: Text(l10n.foodSearchBarcodeAction),
          onPressed: _lookupLoading ? null : _lookup,
        ),
        if (_lookupLoading) ...<Widget>[
          const SizedBox(height: 12),
          const LinearProgressIndicator(),
        ],
        if (response != null) ...<Widget>[
          const SizedBox(height: 16),
          if (!response.found || product == null)
            EmptyHint(
              text: l10n.foodSearchBarcodeNotFound,
              icon: Icons.search_off,
            )
          else ...<Widget>[
            Text(
              l10n.foodSearchBarcodeFound,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Card(
              child: RemoteFoodTile(
                draft: product,
                onOpen: () => _adopt(product),
                onDetails: () => _showDraftDetails(product),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(l10n.foodSearchAddToDiary),
              onPressed: _adopting ? null : () => _adopt(product),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            l10n.foodSearchOrigin(response.origin),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.pickOnly ? l10n.foodSearchPickMode : l10n.foodSearchTitle,
          ),
          actions: <Widget>[
            IconButton(
              tooltip: l10n.foodSearchNewCustom,
              icon: const Icon(Icons.add),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => FoodEditorScreen(controller: widget.controller),
                  ),
                );
              },
            ),
          ],
          bottom: TabBar(
            tabs: <Widget>[
              Tab(text: l10n.foodSearchTabSearch),
              Tab(text: l10n.foodSearchTabBarcode),
            ],
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _searchTab(l10n),
            _barcodeTab(l10n),
          ],
        ),
      ),
    );
  }
}
