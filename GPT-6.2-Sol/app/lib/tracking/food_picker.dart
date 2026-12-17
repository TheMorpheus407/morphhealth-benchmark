import 'package:flutter/material.dart';

import '../ui/common.dart';
import 'food_editors.dart';
import 'widgets.dart';

class PickedFood {
  const PickedFood(this.food, {this.template});

  final Json food;
  final Json? template;
}

Future<PickedFood?> pickFood(
  BuildContext context, {
  bool includeRecent = true,
}) {
  return Navigator.of(context).push<PickedFood>(
    MaterialPageRoute(
      builder: (_) => _FoodPicker(includeRecent: includeRecent),
      fullscreenDialog: true,
    ),
  );
}

enum _FoodSource { online, favorites, custom, recent }

enum _SearchMode { name, barcode }

class _FoodPicker extends StatefulWidget {
  const _FoodPicker({required this.includeRecent});

  final bool includeRecent;

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  final _query = TextEditingController();
  final _localQuery = TextEditingController();
  bool _updatingFavorite = false;
  _FoodSource _source = _FoodSource.online;
  _SearchMode _mode = _SearchMode.name;
  List<Json> _products = const [];
  String? _lastQuery;
  String? _error;
  int _page = 1;
  int _request = 0;
  bool _more = false;
  bool _loading = false;

  @override
  void dispose() {
    _query.dispose();
    _localQuery.dispose();
    super.dispose();
  }

  Future<void> _load({bool next = false}) async {
    final state = AppState.of(context);
    if (state.settings['onlineFood'] != true) return;
    final language = english(context) ? 'en' : 'de';
    final mode = _mode;
    final input = next ? _lastQuery! : _query.text.trim();
    final query = mode == _SearchMode.barcode
        ? input.replaceAll(RegExp(r'\s+'), '')
        : input;
    final inputError = switch (mode) {
      _SearchMode.barcode when !isBarcode(query) => tr(
        context,
        'Gib eine Barcode-Nummer ein.',
        'Enter a numeric barcode.',
      ),
      _SearchMode.name when query.isEmpty => tr(
        context,
        'Gib einen Lebensmittelnamen ein.',
        'Enter a food name.',
      ),
      _SearchMode.name when query.length > 250 => tr(
        context,
        'Die Suche ist auf 250 Zeichen begrenzt.',
        'Search is limited to 250 characters.',
      ),
      _ => null,
    };
    if (inputError != null) {
      setState(() {
        _request++;
        _products = const [];
        _loading = false;
        _lastQuery = null;
        _more = false;
        _error = inputError;
      });
      return;
    }
    final request = ++_request;
    final page = next ? _page + 1 : 1;
    setState(() {
      _loading = true;
      _error = null;
      if (!next) {
        _lastQuery = query;
        _products = const [];
        _more = false;
      }
    });
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      if (mode == _SearchMode.barcode) {
        final data = await state.food.lookup(query, language: language);
        if (!mounted || request != _request) return;
        final product = data['product'] as Json?;
        setState(() {
          _products = product == null ? [] : [product];
          _loading = false;
        });
      } else {
        final data = await state.food.search(query, page, language: language);
        if (!mounted || request != _request) return;
        final combined = {
          for (final product in _products) product['id']: product,
          for (final product in (data['products'] as List).cast<Json>())
            product['id']: product,
        };
        setState(() {
          _products = combined.values.toList();
          _page = page;
          _more = data['hasMore'] == true;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() {
        _loading = false;
        _error = tr(
          context,
          'Open Food Facts ist gerade nicht erreichbar. Versuche es erneut.',
          'Could not reach Open Food Facts. Try again.',
        );
      });
    }
  }

  void _changeMode(_SearchMode mode) {
    setState(() {
      _mode = mode;
      _query.clear();
      _products = const [];
      _lastQuery = null;
      _error = null;
      _more = false;
      _loading = false;
      _request++;
    });
  }

  Future<void> _toggleFavorite(Json food) async {
    if (_updatingFavorite) return;
    final state = AppState.of(context);
    setState(() => _updatingFavorite = true);
    await trackingAction(context, () => state.toggleFavorite(food));
    if (mounted) setState(() => _updatingFavorite = false);
  }

  Future<void> _newFood() async {
    final food = await openCustomFoodEditor(context);
    if (food == null || !mounted) return;
    setState(() {
      _localQuery.clear();
      _source = _FoodSource.custom;
    });
  }

  void _select(Json food, {Json? template}) {
    Navigator.of(context).pop(PickedFood(food, template: template));
  }

  String _sourceLabel(_FoodSource source) => switch (source) {
    _FoodSource.online => tr(context, 'Onlinesuche', 'Online search'),
    _FoodSource.favorites => tr(context, 'Favoriten', 'Favorites'),
    _FoodSource.custom => tr(context, 'Eigene', 'Custom'),
    _FoodSource.recent => tr(context, 'Zuletzt', 'Recent'),
  };

  IconData _sourceIcon(_FoodSource source) => switch (source) {
    _FoodSource.online => Icons.search_rounded,
    _FoodSource.favorites => Icons.star_border_rounded,
    _FoodSource.custom => Icons.create_outlined,
    _FoodSource.recent => Icons.history_rounded,
  };

  String _emptyLocal() => switch (_source) {
    _FoodSource.favorites => tr(
      context,
      'Markiere Lebensmittel mit dem Stern, um sie hier offline wiederzufinden.',
      'Star a food to find it here again offline.',
    ),
    _FoodSource.custom => tr(
      context,
      'Du hast noch keine eigenen Lebensmittel angelegt.',
      'You haven’t created any custom foods yet.',
    ),
    _FoodSource.recent => tr(
      context,
      'Deine erfassten Verzehre erscheinen hier.',
      'Your logged servings will appear here.',
    ),
    _FoodSource.online => '',
  };

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final favorites = (state.settings['favoriteFoodIds'] as List)
        .cast<String>()
        .toSet();
    final online = state.settings['onlineFood'] == true;
    final foods = state.rows('foods');
    final common = switch (_source) {
      _FoodSource.online => online ? _products : <Json>[],
      _FoodSource.favorites => [
        for (final food in foods)
          if (favorites.contains(food['id'])) food,
      ].reversed.toList(),
      _FoodSource.custom => [
        for (final food in foods)
          if (food['source'] == 'custom') food,
      ].reversed.toList(),
      _FoodSource.recent => <Json>[],
    };
    final search = _localQuery.text.trim().toLowerCase();
    bool matches(Json food) =>
        search.isEmpty ||
        '${food['name']} ${food['brand'] ?? ''} ${food['barcode'] ?? ''}'
            .toLowerCase()
            .contains(search);

    final display = _source == _FoodSource.online
        ? common
        : common.where(matches).toList();
    final recent = _source == _FoodSource.recent
        ? (state
              .rows('entries')
              .where((entry) => matches(entry['food'] as Json))
              .toList()
            ..sort(
              (a, b) => '${b['date']} ${b['time'] ?? ''}'.compareTo(
                '${a['date']} ${a['time'] ?? ''}',
              ),
            ))
        : <Json>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Lebensmittel wählen', 'Choose food')),
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final source in _FoodSource.values)
                          if (source != _FoodSource.recent ||
                              widget.includeRecent)
                            ChoiceChip(
                              selected: _source == source,
                              showCheckmark: false,
                              avatar: Icon(_sourceIcon(source), size: 17),
                              label: Text(_sourceLabel(source)),
                              onSelected: (_) =>
                                  setState(() => _source = source),
                            ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_source == _FoodSource.online)
                      _onlineControls(state, online)
                    else ...[
                      if (_source == _FoodSource.custom) ...[
                        FilledButton.icon(
                          onPressed: _newFood,
                          icon: const Icon(Icons.add_rounded),
                          label: Text(
                            tr(
                              context,
                              'Eigenes Lebensmittel anlegen',
                              'Create custom food',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        controller: _localQuery,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search_rounded),
                          labelText: tr(
                            context,
                            'Liste filtern',
                            'Filter list',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_source == _FoodSource.online) ...[
              if (_loading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: LinearProgressIndicator(),
                  ),
                ),
              if (_error != null && online)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: TrackingHint(
                      _error!,
                      icon: Icons.info_outline_rounded,
                    ),
                  ),
                ),
              if (_lastQuery != null && online)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                    child: TrackingSection(
                      tr(
                        context,
                        'Ergebnisse für „$_lastQuery“',
                        'Results for “$_lastQuery”',
                      ),
                    ),
                  ),
                ),
              if (_lastQuery != null &&
                  !_loading &&
                  _error == null &&
                  display.isEmpty &&
                  online)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TrackingHint(
                      tr(
                        context,
                        'Keine passenden Lebensmittel gefunden.',
                        'No matching foods found.',
                      ),
                      icon: Icons.search_rounded,
                    ),
                  ),
                ),
            ] else if (display.isEmpty && recent.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TrackingHint(
                    search.isNotEmpty
                        ? tr(
                            context,
                            'Keine passenden Einträge.',
                            'No matching entries.',
                          )
                        : _emptyLocal(),
                    icon: _sourceIcon(_source),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.builder(
                itemCount: _source == _FoodSource.recent
                    ? recent.length
                    : display.length,
                itemBuilder: (context, index) {
                  final template = _source == _FoodSource.recent
                      ? recent[index]
                      : null;
                  final food = template == null
                      ? display[index]
                      : template['food'] as Json;
                  final isFavorite = favorites.contains(food['id']);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TrackingPanel(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: Text(food['name'] as String),
                        subtitle: _foodSubtitle(food, template),
                        leading: Icon(
                          template != null
                              ? Icons.history_rounded
                              : Icons.restaurant_menu_rounded,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        onTap: () => _select(food, template: template),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_source != _FoodSource.recent &&
                                food['source'] == 'custom')
                              IconButton(
                                tooltip: tr(
                                  context,
                                  'Lebensmittel bearbeiten',
                                  'Edit food',
                                ),
                                onPressed: () =>
                                    openCustomFoodEditor(context, food: food),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                            IconButton(
                              tooltip: isFavorite
                                  ? tr(
                                      context,
                                      'Aus Favoriten entfernen',
                                      'Remove from favorites',
                                    )
                                  : tr(
                                      context,
                                      'Zu Favoriten hinzufügen',
                                      'Add to favorites',
                                    ),
                              onPressed: _updatingFavorite
                                  ? null
                                  : () => _toggleFavorite(food),
                              icon: Icon(
                                isFavorite
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_source == _FoodSource.online && online && _more)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: OutlinedButton(
                    onPressed: _loading ? null : () => _load(next: true),
                    child: Text(
                      tr(context, 'Weitere Ergebnisse', 'More results'),
                    ),
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget? _foodSubtitle(Json food, Json? template) {
    final parts = [
      if (food['brand'] case final String brand) brand,
      if (template != null) ...[
        '${localizedNumber(context, template['amount'] as num)} '
            '${unitLabel(context, template['unit'] as String)}',
        displayDate(context, template['date'] as String),
      ] else if (food['barcode'] case final String barcode)
        barcode,
    ];
    return parts.isEmpty ? null : Text(parts.join(' · '));
  }

  Widget _onlineControls(AppState state, bool online) {
    if (!online) {
      return TrackingPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(
                context,
                'Die Onlinesuche ist ausgeschaltet.',
                'Online search is off.',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => trackingAction(
                context,
                () => state.setSettings({'onlineFood': true}),
              ),
              child: Text(
                tr(context, 'Onlinesuche einschalten', 'Enable online search'),
              ),
            ),
          ],
        ),
      );
    }
    final barcode = _mode == _SearchMode.barcode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<_SearchMode>(
          segments: [
            ButtonSegment(
              value: _SearchMode.name,
              label: Text(tr(context, 'Name', 'Name')),
            ),
            const ButtonSegment(
              value: _SearchMode.barcode,
              label: Text('Barcode'),
            ),
          ],
          selected: {_mode},
          onSelectionChanged: (selected) => _changeMode(selected.first),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _query,
          keyboardType: barcode ? TextInputType.number : TextInputType.text,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _load(),
          decoration: InputDecoration(
            labelText: barcode
                ? tr(context, 'Barcode-Nummer', 'Barcode number')
                : tr(context, 'Lebensmittelname', 'Food name'),
            prefixIcon: Icon(
              barcode ? Icons.numbers_rounded : Icons.search_rounded,
            ),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _loading ? null : () => _load(),
          icon: const Icon(Icons.search_rounded),
          label: Text(tr(context, 'Suchen', 'Search')),
        ),
        const SizedBox(height: 4),
        Text(
          tr(
            context,
            'Daten von Open Food Facts (ODbL)',
            'Data from Open Food Facts (ODbL)',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
