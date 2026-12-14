import 'dart:async';

import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import 'shared.dart';
import '../shared/models.dart';
import '../shared/nutrition.dart';
import '../shared/food_api.dart';
import 'custom_food_screen.dart';
import 'widgets.dart';

/// Ausgewähltes Lebensmittel: either a custom food or an OFF product.
class PickedFood {
  final String? customId;
  final String? barcode;
  final String name;
  final String? brand;
  final NutrientValues per100g;
  final double? portionSize;
  final String? portionUnit;
  final bool isCustom;
  final bool isFavorite;

  PickedFood({
    required this.name,
    this.customId,
    this.barcode,
    this.brand,
    required this.per100g,
    this.portionSize,
    this.portionUnit,
    required this.isCustom,
    required this.isFavorite,
  });

  /// Aus FoodProduct (OFF-Ergebnis).
  factory PickedFood.fromProduct(FoodProduct p, {bool favorite = false}) {
    return PickedFood(
      name: p.name,
      barcode: p.barcode,
      brand: p.brand,
      per100g: p.per100g,
      portionSize: p.servingSize,
      portionUnit: p.servingUnit,
      isCustom: false,
      isFavorite: favorite,
    );
  }

  /// Aus CustomFood (lokal gespeichert).
  factory PickedFood.fromCustomFood(CustomFood food) {
    return PickedFood(
      customId: food.id,
      name: food.name,
      brand: food.brand,
      barcode: food.barcode,
      per100g: food.per100g,
      portionSize: food.portionSize,
      portionUnit: food.portionUnit,
      isCustom: true,
      isFavorite: food.favorite,
    );
  }
}

class FoodPickerScreen extends StatefulWidget {
  const FoodPickerScreen({super.key});

  @override
  State<FoodPickerScreen> createState() => _FoodPickerScreenState();
}

class _FoodPickerScreenState extends State<FoodPickerScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  Timer? _debounce;
  String _query = '';
  List<FoodProduct> _results = [];
  bool _searching = false;
  String? _searchError;
  int _page = 1;
  bool _loadingMore = false;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _searchFocus.requestFocus();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300 &&
        !_loadingMore &&
        _query.trim().isNotEmpty) {
      _loadNextPage();
    }
  }

  void _onSearchChanged(String value) {
    setState(() => _query = value);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () => _search(value));
  }

  Future<void> _search(String query, {bool more = false}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _results = [];
        _page = 1;
        _searchError = null;
      });
      return;
    }
    setState(() => _searching = true);
    try {
      final repo = _foodRepository();
      final page = more ? _page + 1 : 1;
      final products = await repo.search(trimmed, page: page, pageSize: 20);
      setState(() {
        if (more) {
          _results = [..._results, ...products.where((p) => !_results.any((r) => r.barcode == p.barcode))];
          _page = page;
        } else {
          _results = products;
          _page = 1;
        }
        _searching = false;
        _searchError = null;
      });
    } catch (e) {
      setState(() {
        _searching = false;
        _searchError = e.toString();
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_loadingMore || _searching) return;
    setState(() => _loadingMore = true);
    await _search(_query, more: true);
    setState(() => _loadingMore = false);
  }

  FoodRepository _foodRepository() {
    final config = context.store.config;
    return FoodRepository(baseUrl: config.foodBaseUrl, userAgent: config.foodUserAgent);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final data = context.store.data;
    final customFoods = data.customFoods;
    final favorites = data.customFoods.where((f) => f.favorite).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('nutrition.foodPicker.title')), actions: [IconButton(icon: const Icon(Icons.add), tooltip: l10n.t('nutrition.foodPicker.addCustom'), onPressed: () => _newCustomFood(context))]),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              controller: _searchController,
              focusNode: _searchFocus,
              decoration: InputDecoration(
                hintText: l10n.t('nutrition.searchHint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))) : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          if (_searchError != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: InfoBox(icon: 'warning', text: _searchError!),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _page = 1;
                await _search(_query);
              },
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  if (_query.trim().isEmpty) ...[
                    if (favorites.isNotEmpty) ...[_sectionHeader('nutrition.favorites'), _buildCustomList(favorites, context, true)],
                    _sectionHeader('nutrition.custom'),
                    _buildCustomList(customFoods, context, false),
                  ] else if (_searching)
                    const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (_results.isEmpty && _searchError == null)
                    _emptyState(l10n.t('nutrition.searchEmpty'))
                  else
                    ..._results.map((p) => _productTile(context, p)),
                  if (_loadingMore)
                    const Padding(padding: EdgeInsets.all(24), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String key) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(l10n.t(key), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildCustomList(List<CustomFood> foods, BuildContext context, bool showOnly) {
    return Column(
      children: [
        ...foods.map((f) => _customFoodTile(context, f)),
      ],
    );
  }

  Widget _customFoodTile(BuildContext context, CustomFood food) {
    final l10n = context.l10n;
    final energy = food.per100g['energyKcal'];
    return ListTile(
      dense: true,
      leading: Icon(Icons.eco_outlined, color: Theme.of(context).colorScheme.primary),
      title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(energy != null ? '${energy.toStringAsFixed(0)} kcal / 100 g' : l10n.t('nutrition.food.noNutritions')),
      trailing: IconButton(
        icon: Icon(food.favorite ? Icons.star : Icons.star_border, size: 20),
        tooltip: food.favorite ? l10n.t('nutrition.food.favorite') : l10n.t('nutrition.food.notFavorite'),
        onPressed: () {
          context.store.toggleFavoriteCustomFood(food.id).then((_) => setState(() {}));
        },
      ),
      onTap: () => _pickCustom(context, food),
    );
  }

  Widget _productTile(BuildContext context, FoodProduct product) {
    final l10n = context.l10n;
    final energy = product.per100g['energyKcal'];
    final isFavorite = context.store.data.customFoods.any((f) => f.barcode != null && f.barcode == product.barcode);
    return ListTile(
      dense: true,
      title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(
        [
          if (product.brand != null) product.brand!,
          energy != null ? '${energy.toStringAsFixed(0)} kcal / 100 g' : l10n.t('nutrition.food.noNutritions'),
          l10n.t('nutrition.food.off'),
        ].join(' · '),
      ),
      trailing: IconButton(
        icon: Icon(isFavorite ? Icons.star : Icons.star_border, size: 20),
        onPressed: () {
          context.store.toggleFavoriteForProduct(product).then((_) => setState(() {}));
        },
      ),
      onTap: () => _pickFromProduct(context, product),
    );
  }

  Widget _emptyState(String text) {
    return Center(child: Padding(padding: const EdgeInsets.all(48), child: Text(text, textAlign: TextAlign.center)));
  }

  Future<void> _pickCustom(BuildContext context, CustomFood food) async {
    final picked = PickedFood.fromCustomFood(food);
    if (!mounted) return;
    Navigator.pop(context, picked);
  }

  Future<void> _pickFromProduct(BuildContext context, FoodProduct product) async {
    final isFavorite = context.store.data.customFoods.any((f) => f.barcode != null && f.barcode == product.barcode);
    final picked = PickedFood.fromProduct(product, favorite: isFavorite);
    if (!mounted) return;
    Navigator.pop(context, picked);
  }

  Future<void> _newCustomFood(BuildContext context) async {
    final created = await pushScreen<CustomFood>(context, const CustomFoodScreen());
    if (!mounted || created == null) return;
    // Neu erstelltes Food zurückgeben.
    Navigator.pop(context, PickedFood.fromCustomFood(created));
  }
}
