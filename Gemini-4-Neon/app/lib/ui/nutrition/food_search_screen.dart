import 'package:flutter/material.dart';

import '../../core/models/food_item.dart';
import '../../core/models/local_date.dart';
import '../../core/models/meal_entry.dart';
import '../../core/services/food_api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import 'custom_food_editor_screen.dart';
import 'food_detail_log_screen.dart';

/// Unified food discovery screen:
/// 1. Online Open Food Facts name search & barcode lookup (P03, P08)
/// 2. Custom foods & Favorites (P03)
/// 3. Recently logged meals with 1-tap re-log (P03)
class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({
    super.key,
    required this.controller,
    required this.targetDate,
    this.initialMealType,
  });

  final AppController controller;
  final LocalDate targetDate;
  final MealType? initialMealType;

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _queryCtrl = TextEditingController();
  final TextEditingController _barcodeCtrl = TextEditingController();
  final TextEditingController _localFilterCtrl = TextEditingController();

  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  List<FoodItem> _onlineResults = const [];
  int _currentPage = 1;
  bool _hasMore = false;
  int _totalCount = 0;
  bool _hasSearched = false;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _queryCtrl.dispose();
    _barcodeCtrl.dispose();
    _localFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _runNameSearch({int page = 1}) async {
    FocusScope.of(context).unfocus();
    final q = _queryCtrl.text.trim();
    if (q.isEmpty) return;
    if (!widget.controller.preferences.onlineFoodSearchEnabled) return;

    setState(() {
      if (page == 1) {
        _loading = true;
        _error = null;
        _onlineResults = const [];
      } else {
        _loadingMore = true;
      }
      _hasSearched = true;
    });

    try {
      final res = await widget.controller.foodApiClient.search(q, page: page);
      if (!mounted) return;
      setState(() {
        _currentPage = res.page;
        _hasMore = res.hasMore;
        _totalCount = res.totalCount;
        _onlineResults = page == 1
            ? res.products
            : [..._onlineResults, ...res.products];
      });
    } on FoodApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _runBarcodeLookup() async {
    FocusScope.of(context).unfocus();
    final code = _barcodeCtrl.text.trim();
    if (code.isEmpty) return;
    if (!widget.controller.preferences.onlineFoodSearchEnabled) return;
    final l10n = AppLocalizations.of(context);

    setState(() {
      _loading = true;
      _error = null;
      _hasSearched = true;
    });

    try {
      final res = await widget.controller.foodApiClient.lookupBarcode(code);
      if (!mounted) return;
      if (!res.found || res.product == null) {
        setState(() {
          _onlineResults = const [];
          _hasMore = false;
          _totalCount = 0;
          _error = l10n.productNotFound;
        });
      } else {
        setState(() {
          _onlineResults = [res.product!];
          _hasMore = false;
          _totalCount = 1;
        });
      }
    } on FoodApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openFoodForLog(FoodItem food) async {
    final logged = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FoodDetailLogScreen(
          controller: widget.controller,
          food: food,
          initialDate: widget.targetDate,
          initialMealType: widget.initialMealType,
        ),
      ),
    );
    if (logged == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.addFood),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final created = await Navigator.push<FoodItem>(
                context,
                MaterialPageRoute(
                  builder: (_) => CustomFoodEditorScreen(
                    controller: widget.controller,
                  ),
                ),
              );
              if (created != null && mounted) {
                await _openFoodForLog(created);
              }
            },
            icon: const Icon(Icons.add),
            label: Text(l10n.customFoods),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: l10n.t('Online', 'Online')),
            Tab(text: l10n.t('Gespeichert', 'Saved')),
            Tab(text: l10n.recentLogs),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) => TabBarView(
            controller: _tabController,
            children: [
              _buildOnlineTab(context, l10n),
              _buildLocalFoodsTab(context, l10n),
              _buildRecentTab(context, l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOnlineTab(BuildContext context, AppLocalizations l10n) {
    final onlineEnabled = widget.controller.preferences.onlineFoodSearchEnabled;
    if (!onlineEnabled) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 42),
              const SizedBox(height: 12),
              Text(
                l10n.onlineSearchDisabled,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () =>
                    widget.controller.setOnlineFoodSearchEnabled(true),
                child: Text(l10n.enableOnlineSearch),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _queryCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _runNameSearch(page: 1),
                      decoration: InputDecoration(
                        labelText: l10n.searchFoods,
                        hintText: l10n.t('z. B. Haferflocken, Joghurt', 'e.g. Oats, Yogurt'),
                        prefixIcon: const Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _loading ? null : () => _runNameSearch(page: 1),
                    child: Text(l10n.search),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _barcodeCtrl,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _runBarcodeLookup(),
                      decoration: InputDecoration(
                        labelText: l10n.barcodeNumber,
                        hintText: '20003166',
                        prefixIcon: const Icon(Icons.qr_code_2),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _loading ? null : _runBarcodeLookup,
                    child: Text(l10n.t('Abrufen', 'Lookup')),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        Expanded(
          child: _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                )
              : !_hasSearched
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l10n.openFoodFactsHint,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ),
                    )
                  : _onlineResults.isEmpty
                      ? Center(child: Text(l10n.noSearchResults))
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: _onlineResults.length + (_hasMore ? 2 : 1),
                          itemBuilder: (ctx, idx) {
                            if (idx == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  l10n.resultsCount(_totalCount),
                                  style: Theme.of(ctx).textTheme.bodySmall,
                                ),
                              );
                            }
                            final itemIdx = idx - 1;
                            if (itemIdx >= _onlineResults.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: OutlinedButton(
                                  onPressed: _loadingMore
                                      ? null
                                      : () => _runNameSearch(
                                            page: _currentPage + 1,
                                          ),
                                  child: _loadingMore
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(l10n.loadMore),
                                ),
                              );
                            }
                            final food = _onlineResults[itemIdx];
                            return _FoodListTile(
                              food: food,
                              controller: widget.controller,
                              onTap: () => _openFoodForLog(food),
                            );
                          },
                        ),
        ),
      ],
    );
  }

  Widget _buildLocalFoodsTab(BuildContext context, AppLocalizations l10n) {
    final query = _localFilterCtrl.text.trim().toLowerCase();
    final foods = widget.controller.repository.allFoods.where((f) {
      if (_favoritesOnly && !f.isFavorite) return false;
      if (query.isEmpty) return true;
      final hay = '${f.name} ${f.brand ?? ''} ${f.barcode ?? ''}'.toLowerCase();
      return hay.contains(query);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _localFilterCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l10n.search,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                selected: _favoritesOnly,
                label: Text(l10n.favorites),
                onSelected: (v) => setState(() => _favoritesOnly = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: foods.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(l10n.noEntriesYet),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () async {
                            final created = await Navigator.push<FoodItem>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CustomFoodEditorScreen(
                                  controller: widget.controller,
                                ),
                              ),
                            );
                            if (created != null && mounted) {
                              await _openFoodForLog(created);
                            }
                          },
                          icon: const Icon(Icons.add),
                          label: Text(l10n.createCustomFood),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: foods.length,
                  itemBuilder: (ctx, i) {
                    final f = foods[i];
                    return _FoodListTile(
                      food: f,
                      controller: widget.controller,
                      onTap: () => _openFoodForLog(f),
                      onEdit: f.source == FoodSource.custom
                          ? () async {
                              await Navigator.push<FoodItem>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => CustomFoodEditorScreen(
                                    controller: widget.controller,
                                    existing: f,
                                  ),
                                ),
                              );
                            }
                          : null,
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRecentTab(BuildContext context, AppLocalizations l10n) {
    final recent = widget.controller.repository.recentMeals(limit: 40);
    if (recent.isEmpty) {
      return Center(child: Text(l10n.noEntriesYet));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: recent.length,
      itemBuilder: (ctx, i) {
        final meal = recent[i];
        final c = meal.computedNutrients;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              title: Text(
                meal.foodName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                '${l10n.formatNumber(meal.amount)} ${l10n.amountUnitShort(meal.unit)} · '
                '${c.caloriesKcal.round()} kcal · '
                'P ${l10n.formatNumber(c.proteinG)}g · '
                'KH ${l10n.formatNumber(c.carbsG)}g · '
                'F ${l10n.formatNumber(c.fatG)}g',
              ),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  await widget.controller.relogMeal(
                    meal,
                    targetDate: widget.targetDate,
                    mealType: widget.initialMealType ?? meal.mealType,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.relogged)),
                    );
                    Navigator.pop(context, true);
                  }
                },
                child: Text(l10n.logAgain),
              ),
              onTap: () => _openFoodForLog(meal.toSnapshotFoodItem()),
            ),
          ),
        );
      },
    );
  }
}

class _FoodListTile extends StatelessWidget {
  const _FoodListTile({
    required this.food,
    required this.controller,
    required this.onTap,
    this.onEdit,
  });

  final FoodItem food;
  final AppController controller;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final saved = controller.repository.getFoodById(food.id);
    final isFav = saved?.isFavorite ?? food.isFavorite;
    final p = food.nutrientsPer100;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          title: Text(
            food.displayNameForLocale(l10n.languageCode),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (food.brand != null && food.brand!.isNotEmpty)
                Text(
                  food.brand!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                '${p.caloriesKcal.round()} kcal / 100${food.baseUnit.jsonValue} · '
                'P ${l10n.formatNumber(p.proteinG)}g · '
                '${l10n.isEn ? 'C' : 'KH'} ${l10n.formatNumber(p.carbsG)}g · '
                'F ${l10n.formatNumber(p.fatG)}g',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: l10n.edit,
                  onPressed: onEdit,
                ),
              IconButton(
                icon: Icon(
                  isFav ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: isFav ? Colors.amber.shade700 : null,
                ),
                tooltip: l10n.favorites,
                onPressed: () => controller.toggleFavoriteFood(food),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
