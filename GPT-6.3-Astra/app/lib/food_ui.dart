import 'ui.dart';

part 'food_widgets.dart';

void editFoodEntry(BuildContext context, Json entry) {
  if (entry['kind'] == 'meal') {
    pushPage(context, _MealForm(entry['food'], entry: entry));
  } else {
    pushPage(
      context,
      _DrinkForm(water: entry['kind'] == 'water', entry: entry),
    );
  }
}

void addMeal(BuildContext context) => pushPage(context, const _Catalog());
void addDrink(BuildContext context, {required bool water}) =>
    pushPage(context, _DrinkForm(water: water));
void editGoals(BuildContext context) => pushPage(context, const _GoalForm());

class FoodTab extends StatelessWidget {
  const FoodTab({super.key});

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final entries = j.on(j.date);
    final day = nutritionDay(entries, j.date);
    final values = _Values.day(day);
    final meals = entries.where((e) => e['kind'] == 'meal').toList();
    final drinks = entries
        .where((e) => e['kind'] == 'water' || e['kind'] == 'caffeine')
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      children: [
        const DateStrip(),
        _gap,
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => addMeal(context),
                icon: const Icon(Icons.add),
                label: Text(j.t('Lebensmittel', 'Add food')),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => editGoals(context),
              icon: const Icon(Icons.flag_outlined, size: 19),
              label: Text(j.t('Ziele', 'Goals')),
            ),
          ],
        ),
        _gap,
        Panel(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NutrientSummary(values, goals: j.settings['goals']),
              const Divider(height: 18),
              TextButton(
                onPressed: () => pushPage(context, _DayDetails(day)),
                child: Row(
                  children: [
                    const Icon(Icons.view_list_outlined, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(j.t('Alle Nährstoffe', 'All nutrients')),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ],
          ),
        ),
        _gap,
        _Hydration(day),
        SectionTitle(
          j.t('Mahlzeiten', 'Meals'),
          trailing: IconButton(
            tooltip: j.t('Lebensmittel hinzufügen', 'Add food'),
            onPressed: () => addMeal(context),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ),
        if (meals.isEmpty)
          Panel(
            onTap: () => addMeal(context),
            child: Row(
              children: [
                const Icon(Icons.restaurant_outlined, color: teal),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    j.t('Erste Mahlzeit eintragen', 'Log your first meal'),
                  ),
                ),
                const Icon(Icons.chevron_right, color: muted),
              ],
            ),
          ),
        for (final key in _meals)
          if (meals.any((e) => e['meal'] == key)) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(mealName(key, j.en), style: _bold),
            ),
            for (final e in meals.reversed.where((e) => e['meal'] == key))
              _MealTile(e),
          ],
        if (drinks.isNotEmpty) ...[
          SectionTitle(j.t('Wasser & Koffein', 'Water & caffeine')),
          for (final e in drinks) EntryTile(e),
        ],
      ],
    );
  }
}

class _MealTile extends StatelessWidget {
  final Json entry;
  const _MealTile(this.entry);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final values = _Values.entry(entry);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: () => editFoodEntry(context, entry),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry['food']['name'], style: _bold),
                      Text(
                        '${entry["time"]} · ${_quantity(entry, j.en)}',
                        style: _caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: j.t('Erneut eintragen', 'Log again'),
                  onPressed: () => pushPage(
                    context,
                    _MealForm(entry['food'], repeat: entry),
                  ),
                  icon: const Icon(Icons.replay, color: teal),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final key in _primaryKeys)
                  Text(
                    '${key == "kcal" ? "" : "${nutrientName(key, j.en)} "}${values.value(key, j.en)}',
                    style: key == 'kcal' ? _bold : _caption,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDetails extends StatelessWidget {
  final Json day;
  const _DayDetails(this.day);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(j.t('Tageswerte', 'Daily totals'))),
      body: ListView(
        padding: _insets,
        children: [
          Text(displayDate(dateOf(day['date']), j.en), style: _bold),
          _gap,
          Text(
            '${j.t("Wasser", "Water")} · ${displayNum(day["water_ml"], j.en)} ml',
          ),
          Text(
            '${j.t("Zusätzliches Koffein", "Extra caffeine")} · ${displayNum(day["extra_caffeine_mg"], j.en)} mg',
          ),
          _Hint(
            j.t(
              'Koffein in der Tabelle umfasst Lebensmittel und zusätzliche Einträge.',
              'Caffeine in the table includes food and extra entries.',
            ),
          ),
          _Breakdown(_Values.day(day)),
        ],
      ),
    );
  }
}

class _Hydration extends StatelessWidget {
  final Json day;
  const _Hydration(this.day);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final goal = j.settings['goals']['water_ml'];
    final values = _Values.day(day);
    final legend = values.legend(j.en, ['caffeine']);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, color: blue, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(j.t('Wasser', 'Water'), style: _bold)),
              Expanded(
                flex: 2,
                child: Text(
                  '${displayNum(day["water_ml"], j.en)} ml${goal == null ? "" : " / ${displayNum(goal, j.en, 4)} ml"}',
                  textAlign: TextAlign.end,
                ),
              ),
              IconButton(
                tooltip: j.t('Wasser eintragen', 'Log water'),
                icon: const Icon(Icons.add_circle_outline, color: blue),
                onPressed: () => addDrink(context, water: true),
              ),
            ],
          ),
          _Progress(day['water_ml'], goal, color: blue),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final ml in [150, 250, 500])
                ActionChip(
                  label: Text('+ $ml ml'),
                  backgroundColor: blue.withValues(alpha: .07),
                  side: BorderSide.none,
                  onPressed: () async {
                    final saved = await j.save(
                      _drink(true, j.day, clockTime(DateTime.now()), ml),
                    );
                    if (saved && context.mounted) {
                      toast(
                        context,
                        j.t(
                          '$ml ml Wasser eingetragen',
                          'Logged $ml ml of water',
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
          const Divider(height: 12),
          Row(
            children: [
              const Icon(Icons.local_cafe_outlined, color: teal, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(j.t('Koffein', 'Caffeine'), style: _bold)),
              Expanded(
                flex: 2,
                child: Text(
                  values.value('caffeine', j.en),
                  textAlign: TextAlign.end,
                ),
              ),
              IconButton(
                tooltip: j.t('Koffein eintragen', 'Log caffeine'),
                icon: const Icon(Icons.add_circle_outline, color: teal),
                onPressed: () => addDrink(context, water: false),
              ),
            ],
          ),
          if (legend.isNotEmpty) _Hint(legend),
        ],
      ),
    );
  }
}

Json _drink(bool water, DateTime day, String time, num amount, {String? id}) =>
    {
      'id': id ?? uid(),
      'kind': water ? 'water' : 'caffeine',
      'date': iso(day),
      'time': time,
      'amount': amount,
    };

Future<void> _removeEntry(BuildContext context, Journal j, Json entry) async {
  final ok = await confirm(
    context,
    j.t('Eintrag löschen?', 'Delete entry?'),
    '${displayDate(dateOf(entry["date"]), j.en)} · ${entry["time"]}',
    action: j.t('Löschen', 'Delete'),
    danger: true,
  );
  if (ok && context.mounted && await j.remove(entry['id']) && context.mounted) {
    Navigator.pop(context);
  }
}

class _DrinkForm extends StatefulWidget {
  final bool water;
  final Json? entry;
  const _DrinkForm({required this.water, this.entry});
  @override
  State<_DrinkForm> createState() => _DrinkFormState();
}

class _DrinkFormState extends State<_DrinkForm> {
  final _form = GlobalKey<FormState>();
  DateTime? _day;
  late String _time = widget.entry?['time'] ?? clockTime(DateTime.now());
  final _amount = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save(Journal j) async {
    if (!_valid(_form)) return;
    setState(() => _busy = true);
    final ok = await j.save(
      _drink(
        widget.water,
        _day!,
        _time,
        number(_amount.text)!,
        id: widget.entry?['id'],
      ),
    );
    if (!mounted) return;
    if (ok) {
      j.select(_day!);
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final e = widget.entry;
    if (_day == null) {
      _day = e == null ? j.day : dateOf(e['date']);
      _amount.text = _input(e?['amount'], j.en);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.water ? j.t('Wasser', 'Water') : j.t('Koffein', 'Caffeine'),
        ),
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: _insets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NumberField(
                last: true,
                label: j.t('Menge', 'Amount'),
                suffix: widget.water ? 'ml' : 'mg',
                controller: _amount,
                autofocus: true,
              ),
              if (!widget.water)
                _Hint(
                  j.t(
                    'Nur zusätzliches Koffein eintragen. Angaben aus Lebensmitteln zählen bereits mit.',
                    'Only enter extra caffeine. Caffeine from food is already included.',
                  ),
                ),
              _gap,
              _When(
                _day!,
                _time,
                onDay: (d) => setState(() => _day = d),
                onTime: (t) => setState(() => _time = t),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _Commit(
        busy: _busy,
        save: () => _save(j),
        remove: e == null ? null : () => _removeEntry(context, j, e),
      ),
    );
  }
}

// The same picker can start an entry or replace one food in an existing meal.
class _Catalog extends StatefulWidget {
  final bool picking;
  const _Catalog({this.picking = false});
  @override
  State<_Catalog> createState() => _CatalogState();
}

enum _Filter { all, favorite, custom, recent }

class _CatalogState extends State<_Catalog> {
  final _query = TextEditingController();
  _Filter _filter = _Filter.all;
  final _results = <Json>[];
  int _request = 0;
  bool _loading = false;
  bool _more = false;
  bool _searched = false;
  String? _error;
  int _page = 0;

  String get _term => _query.text.trim();
  bool get _barcode => RegExp(r'^\d+$').hasMatch(_term);

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _request++;
      _loading = false;
      _searched = false;
      _more = false;
      _page = 0;
      _results.clear();
      _error = null;
    });
  }

  Future<void> _search(Journal j, {bool next = false}) async {
    FocusScope.of(context).unfocus();
    if (_loading) return;
    if (_term.isEmpty) {
      toast(
        context,
        j.t('Name oder Barcode eingeben', 'Enter a name or barcode'),
      );
      return;
    }
    if (!j.settings['online']) {
      final enable = await confirm(
        context,
        j.t('Online-Suche aktivieren?', 'Enable online search?'),
        j.t(
          'Nur bei einer Suche senden wir deinen Suchbegriff oder Barcode an die Lebensmitteldatenbank ($foodBase). In den Einstellungen kannst du die Suche wieder ausschalten.',
          'When you search, only the query or barcode is sent to the food database ($foodBase). You can turn search off again in settings.',
        ),
        action: j.t('Aktivieren und suchen', 'Enable and search'),
      );
      if (!enable ||
          !mounted ||
          !await j.configure({'online': true}) ||
          !mounted) {
        return;
      }
    }
    if (!next) _reset();
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
      _searched = true;
    });
    try {
      final result = _barcode
          ? <String, dynamic>{
              'foods': <Json>[await j.api.lookup(_term)],
              'has_more': false,
            }
          : await j.api.search(_term, _page + 1);
      if (!mounted || request != _request) return;
      setState(() {
        final savedByCode = {
          for (final f in j.foods)
            if (f['source'] == 'off') f['barcode']: f,
        };
        for (final food in (result['foods'] as List).cast<Json>()) {
          final saved = savedByCode[food['barcode']];
          // Portable ids can differ from OFF defaults. Preserve a matching
          // record and its conversions without overwriting unrelated foods.
          _results.add({
            ...food,
            if (saved != null)
              'id': saved['id']
            else if (_library.containsKey(food['id']))
              'id': uid(),
            if (saved?['unit'] == food['unit'] &&
                saved?['serving'] != null &&
                food['serving'] == null)
              'serving': saved!['serving'],
            if (saved?['density'] != null) 'density': saved!['density'],
          });
        }
        _more = result['has_more'];
        _page++;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = foodError(e, j.en);
        _loading = false;
      });
    }
  }

  Future<void> _choose(Json food, {Json? repeat}) async {
    FocusScope.of(context).unfocus();
    if (widget.picking) {
      Navigator.pop(context, food);
      return;
    }
    final saved = await pushPage<bool>(
      context,
      _MealForm(food, repeat: repeat),
    );
    if (mounted && saved == true) Navigator.pop(context);
  }

  Future<void> _custom([Json? existing]) async {
    final food = await pushPage<Json>(context, _CustomForm(existing));
    if (!mounted || food == null) return;
    _query.clear();
    _filter = _Filter.custom;
    _reset();
    if (existing == null) await _choose(food);
  }

  Json? _source;
  late Map<String, Json> _library;
  late List<Json> _sorted;
  List<Json>? _history;

  // Journal replaces its document after a write. Reuse the sorted lists on
  // every other build, in particular during local search as the user types.
  void _prepare(Journal j) {
    if (identical(_source, j.document)) return;
    _source = j.document;
    _library = {for (final f in j.foods) f['id'] as String: f};
    _sorted = _library.values.toList()
      ..sort(
        (a, b) => a['favorite'] != b['favorite']
            ? (a['favorite'] ? -1 : 1)
            : (a['name'] as String).toLowerCase().compareTo(
                (b['name'] as String).toLowerCase(),
              ),
      );
    _history = null;
  }

  List<Json> _mealsNewestFirst(Journal j) {
    return _history ??= j.entries.where((e) => e['kind'] == 'meal').toList()
      ..sort((a, b) {
        final date = (b['date'] as String).compareTo(a['date']);
        return date == 0 ? (b['time'] as String).compareTo(a['time']) : date;
      });
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    _prepare(j);
    final q = _term.toLowerCase();
    bool matches(Json f) =>
        q.isEmpty ||
        '${f["name"]} ${f["brand"] ?? ""} ${f["barcode"] ?? ""}'
            .toLowerCase()
            .contains(q);
    final recent = _filter == _Filter.recent;
    final items = recent
        ? _mealsNewestFirst(j).where((e) => matches(e['food'])).toList()
        : _sorted
              .where(
                (f) =>
                    matches(f) &&
                    switch (_filter) {
                      _Filter.favorite => f['favorite'] as bool,
                      _Filter.custom => f['source'] == 'custom',
                      _ => true,
                    },
              )
              .toList();
    final filters = {
      _Filter.all: j.t('Alle', 'All'),
      _Filter.favorite: j.t('Favoriten', 'Favorites'),
      _Filter.custom: j.t('Eigene', 'My foods'),
      _Filter.recent: j.t('Zuletzt', 'Recent'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(j.t('Lebensmittel', 'Foods'))),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverList.list(
                children: [
                  _gap,
                  TextField(
                    controller: _query,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => _reset(),
                    onSubmitted: (_) => _search(j),
                    maxLength: 300,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: j.t('Name oder Barcode', 'Name or barcode'),
                      counterText: '',
                      prefixIcon: Icon(
                        _barcode ? Icons.barcode_reader : Icons.search,
                      ),
                      suffixIcon: _term.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: j.t('Löschen', 'Clear'),
                              onPressed: () {
                                _query.clear();
                                _reset();
                              },
                            ),
                    ),
                  ),
                  _gap,
                  FilledButton.icon(
                    onPressed: _loading ? null : () => _search(j),
                    icon: Icon(_barcode ? Icons.barcode_reader : Icons.search),
                    label: Text(
                      _barcode
                          ? j.t(
                              'Barcode bei Open Food Facts suchen',
                              'Look up barcode on Open Food Facts',
                            )
                          : j.t(
                              'Bei Open Food Facts suchen',
                              'Search Open Food Facts',
                            ),
                    ),
                  ),
                  if (!j.settings['online'])
                    _Hint(
                      j.t(
                        'Online-Suche ist aus. Du kannst sie beim Suchen aktivieren.',
                        'Online search is off. You can enable it when you search.',
                      ),
                    ),
                  if (_searched) ...[
                    _Hint(
                      j.t(
                        'Open Food Facts · ODbL · Angaben vor dem Eintragen prüfen.',
                        'Open Food Facts · ODbL · Check values before logging.',
                      ),
                    ),
                    for (final food in _results)
                      _FoodChoice(
                        food,
                        saved: _library[food['id']],
                        onTap: () => _choose(food),
                      ),
                    if (_loading)
                      const LinearProgressIndicator()
                    else if (_error != null)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      )
                    else if (_results.isEmpty)
                      _Hint(
                        j.t(
                          'Keine Treffer. Versuche einen anderen Suchbegriff.',
                          'No results. Try another search term.',
                        ),
                      ),
                    if (_more && !_loading)
                      OutlinedButton(
                        onPressed: () => _search(j, next: true),
                        child: Text(j.t('Mehr laden', 'Load more')),
                      ),
                  ],
                  SectionTitle(j.t('Meine Bibliothek', 'My library')),
                  OutlinedButton.icon(
                    onPressed: () => _custom(),
                    icon: const Icon(Icons.add),
                    label: Text(j.t('Eigenes Lebensmittel', 'Create food')),
                  ),
                  _gap,
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      for (final f in filters.entries)
                        ChoiceChip(
                          showCheckmark: false,
                          label: Text(f.value),
                          selected: f.key == _filter,
                          onSelected: (_) => setState(() => _filter = f.key),
                        ),
                    ],
                  ),
                  _gap,
                  if (items.isEmpty)
                    _Hint(
                      q.isNotEmpty
                          ? j.t(
                              'Kein passender Eintrag in dieser Liste.',
                              'No matches in this list.',
                            )
                          : switch (_filter) {
                              _Filter.favorite => j.t(
                                'Tippe auf das Herz bei einem Lebensmittel, um es hier zu speichern.',
                                'Tap the heart next to a food to save it here.',
                              ),
                              _Filter.recent => j.t(
                                'Hier kannst du frühere Mahlzeiten erneut eintragen.',
                                'You can log previous meals again here.',
                              ),
                              _ => j.t(
                                'Eigene und gespeicherte Lebensmittel bleiben auch offline verfügbar.',
                                'Your own and saved foods are available offline.',
                              ),
                            },
                    ),
                ],
              ),
              SliverList.builder(
                itemCount: items.length,
                itemBuilder: (_, index) {
                  final item = items[index];
                  if (recent) {
                    return _FoodChoice(
                      item['food'],
                      saved: _library[item['food']['id']],
                      repeat: item,
                      onTap: () => _choose(item['food'], repeat: item),
                    );
                  }
                  return _FoodChoice(
                    item,
                    saved: item,
                    onTap: () => _choose(item),
                    onEdit: item['source'] == 'custom'
                        ? () => _custom(item)
                        : null,
                  );
                },
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Heart extends StatelessWidget {
  final Json food;
  final Json? saved;
  final ValueChanged<bool>? onWriting;
  const _Heart(this.food, this.saved, {this.onWriting});
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final favorite = saved?['favorite'] == true;
    return IconButton(
      tooltip: favorite
          ? j.t('Aus Favoriten entfernen', 'Remove from favorites')
          : j.t('Zu Favoriten hinzufügen', 'Add to favorites'),
      icon: Icon(
        favorite ? Icons.favorite : Icons.favorite_border,
        color: favorite ? rose : muted,
      ),
      onPressed: () async {
        onWriting?.call(true);
        await j.saveFood({...(saved ?? food), 'favorite': !favorite});
        if (context.mounted) onWriting?.call(false);
      },
    );
  }
}

class _FoodChoice extends StatelessWidget {
  final Json food;
  final Json? saved;
  final Json? repeat;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  const _FoodChoice(
    this.food, {
    required this.onTap,
    this.saved,
    this.repeat,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final e = repeat;
    final values = e == null ? _Values.food(food) : _Values.entry(e);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        onTap: onTap,
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(food['name'], style: _bold),
                  if (e != null)
                    Text(
                      '${displayDate(dateOf(e["date"]), j.en)} · ${mealName(e["meal"], j.en)}',
                      style: _caption,
                    )
                  else if (food['brand'] != null || food['barcode'] != null)
                    Text(
                      [
                        food['brand'],
                        food['barcode'],
                      ].whereType<String>().join(' · '),
                      style: _caption,
                    ),
                  const SizedBox(height: 4),
                  Text(
                    '${e == null ? "100 ${food["unit"]}" : _quantity(e, j.en)} · ${values.value("kcal", j.en)}',
                    style: _caption.copyWith(
                      color: teal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: j.t('Lebensmittel bearbeiten', 'Edit food'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
            _Heart(food, saved),
          ],
        ),
      ),
    );
  }
}

class _MealForm extends StatefulWidget {
  final Json food;
  final Json? entry;
  final Json? repeat;
  const _MealForm(this.food, {this.entry, this.repeat});
  @override
  State<_MealForm> createState() => _MealFormState();
}

class _MealFormState extends State<_MealForm> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _portion = TextEditingController();
  final _density = TextEditingController();
  late Json _food;
  late String _unitKey;
  late String _time;
  late String _meal;
  DateTime? _day;
  bool _busy = false;
  bool _picked = false;
  bool _savingFavorite = false;

  @override
  void dispose() {
    _amount.dispose();
    _portion.dispose();
    _density.dispose();
    super.dispose();
  }

  void _use(Json food, Journal j, [Json? initial]) {
    _food = food;
    _amount.text = _input(initial?['amount'] ?? 100, j.en);
    _unitKey = initial?['unit'] ?? food['unit'];
    _portion.text = _input(food['serving'], j.en);
    _density.text = _input(food['density'], j.en);
  }

  Future<void> _replace(Journal j) async {
    final food = await pushPage<Json>(context, const _Catalog(picking: true));
    if (food == null || !mounted) return;
    setState(() {
      _picked = true;
      _use(food, j);
    });
  }

  void _switch(String key) {
    setState(() {
      if (key == 'serving' &&
          _unitKey != 'serving' &&
          number(_amount.text) == 100) {
        _amount.text = '1';
      }
      if (_unitKey == 'serving' &&
          key != 'serving' &&
          number(_amount.text) == 1) {
        _amount.text = '100';
      }
      _unitKey = key;
    });
  }

  Json? _draft(Json? saved) {
    final n = number(_amount.text);
    final serving = number(_portion.text);
    final density = number(_density.text);
    if (n == null || n < .0001 || n > 1000000) return null;
    final snapshot = <String, dynamic>{
      ..._food,
      'favorite': saved?['favorite'] ?? false,
    };
    if (_unitKey == 'serving') {
      if (serving == null || serving < .0001 || serving > 1000000) return null;
      snapshot['serving'] = serving;
    } else if (_unitKey != _food['unit']) {
      if (density == null || density < .001 || density > 100) return null;
      snapshot['density'] = density;
    }
    return {
      'id': widget.entry?['id'],
      'date': iso(_day!),
      'time': _time,
      'kind': 'meal',
      'food': snapshot,
      'amount': n,
      'unit': _unitKey,
      'meal': _meal,
    };
  }

  Future<void> _save(Journal j, Json? saved) async {
    if (!_valid(_form)) return;
    final entry = _draft(saved);
    if (entry == null) return;
    entry['id'] ??= uid();
    setState(() => _busy = true);
    final fresh = _picked || (widget.entry == null && widget.repeat == null);
    final ok = await j.save(
      entry,
      food: _food['source'] == 'off' && fresh ? entry['food'] : null,
    );
    if (!mounted) return;
    if (ok) {
      j.select(_day!);
      Navigator.pop(context, true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final e = widget.entry;
    if (_day == null) {
      _day = e == null ? j.day : dateOf(e['date']);
      final now = DateTime.now();
      _time = e?['time'] ?? clockTime(now);
      final initial = e ?? widget.repeat;
      _meal =
          initial?['meal'] ??
          switch (now.hour) {
            >= 5 && < 11 => 'breakfast',
            >= 11 && < 15 => 'lunch',
            >= 17 && < 22 => 'dinner',
            _ => 'snack',
          };
      _use(widget.food, j, initial);
    }
    final saved = j.foods.where((f) => f['id'] == _food['id']).firstOrNull;
    final draft = _draft(saved);
    final values = draft == null ? null : _Values.entry(draft);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          e != null
              ? j.t('Eintrag ändern', 'Edit entry')
              : widget.repeat != null
              ? j.t('Erneut eintragen', 'Log again')
              : j.t('Mahlzeit', 'Meal'),
        ),
        actions: [
          AbsorbPointer(
            absorbing: _savingFavorite || _busy,
            child: _Heart(
              _food,
              saved,
              onWriting: (writing) => setState(() => _savingFavorite = writing),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: _insets,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Panel(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _food['name'],
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            _Hint(_source(_food, j.en)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: j.t('Lebensmittel wechseln', 'Replace food'),
                        onPressed: () => _replace(j),
                        icon: const Icon(Icons.swap_horiz, color: teal),
                      ),
                    ],
                  ),
                ),
                _gap,
                _NumberField(
                  label: j.t('Menge', 'Amount'),
                  suffix: _unit(_unitKey, j.en, number(_amount.text)),
                  last: _unitKey == _food['unit'],
                  controller: _amount,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final unit in ['g', 'ml', 'serving'])
                      ChoiceChip(
                        label: Text(_unit(unit, j.en)),
                        selected: _unitKey == unit,
                        onSelected: (_) => _switch(unit),
                      ),
                  ],
                ),
                if (_unitKey == 'serving') ...[
                  _gap,
                  _NumberField(
                    key: const ValueKey('portion'),
                    label: j.t('Größe einer Portion', 'Serving size'),
                    suffix: _food['unit'],
                    controller: _portion,
                    last: true,
                    onChanged: (_) => setState(() {}),
                  ),
                ] else if (_unitKey != _food['unit']) ...[
                  _gap,
                  _NumberField(
                    key: const ValueKey('density'),
                    label: j.t('Dichte', 'Density'),
                    suffix: 'g/ml',
                    controller: _density,
                    last: true,
                    min: .001,
                    max: 100,
                    onChanged: (_) => setState(() {}),
                  ),
                  _Hint(
                    j.t(
                      'Zum Umrechnen von g und ml brauchen wir das Gewicht von 1 ml.',
                      'To convert between g and ml, enter the weight of 1 ml.',
                    ),
                  ),
                ],
                _gap,
                _When(
                  _day!,
                  _time,
                  onDay: (d) => setState(() => _day = d),
                  onTime: (t) => setState(() => _time = t),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final meal in _meals)
                      ChoiceChip(
                        label: Text(mealName(meal, j.en)),
                        selected: meal == _meal,
                        onSelected: (_) => setState(() => _meal = meal),
                      ),
                  ],
                ),
                _gap,
                if (values != null) Panel(child: _NutrientSummary(values)),
                if (e != null)
                  TextButton.icon(
                    onPressed: () async {
                      final saved = await pushPage<bool>(
                        context,
                        _MealForm(e['food'], repeat: e),
                      );
                      if (context.mounted && saved == true) {
                        Navigator.pop(context, true);
                      }
                    },
                    icon: const Icon(Icons.replay),
                    label: Text(
                      j.t('Original erneut eintragen', 'Log original again'),
                    ),
                  ),
                SectionTitle(
                  values == null
                      ? j.t(
                          'Nährwerte je 100 ${_food["unit"]}',
                          'Nutrition per 100 ${_food["unit"]}',
                        )
                      : j.t('Nährwerte', 'Nutrition facts'),
                ),
                _Breakdown(
                  values ?? _Values.food(_food),
                  base: values == null ? null : _Values.food(_food),
                  unit: _food['unit'],
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _Commit(
        busy: _busy || _savingFavorite,
        save: () => _save(j, saved),
        label: e == null ? j.t('Eintragen', 'Log meal') : null,
        remove: e == null ? null : () => _removeEntry(context, j, e),
      ),
    );
  }
}

class _CustomForm extends StatefulWidget {
  final Json? food;
  const _CustomForm(this.food);
  @override
  State<_CustomForm> createState() => _CustomFormState();
}

class _CustomFormState extends State<_CustomForm> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  late String _base = widget.food?['unit'] ?? 'g';
  late bool _favorite = widget.food?['favorite'] ?? false;
  bool _busy = false;

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _delete(Journal j) async {
    final ok = await confirm(
      context,
      j.t('Lebensmittel löschen?', 'Delete food?'),
      j.t(
        'Vorhandene Tagebucheinträge bleiben erhalten.',
        'Previous diary entries will be kept.',
      ),
      action: j.t('Löschen', 'Delete'),
      danger: true,
    );
    if (ok && mounted && await j.removeFood(widget.food!['id']) && mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _save(Journal j) async {
    if (!_valid(_form)) return;
    setState(() => _busy = true);
    final nutrients = <String, num>{
      for (final key in nutrientKeys) key: ?number(_fields[key]!.text),
    };
    final estimated = [
      for (final key in widget.food?['estimated'] ?? [])
        if (nutrients[key] != null &&
            nutrients[key] == widget.food?['nutrients'][key])
          key,
    ];
    final food = <String, dynamic>{
      'id': widget.food?['id'] ?? uid(),
      'name': _fields['name']!.text.trim(),
      for (final key in ['brand', 'barcode'])
        if (_fields[key]!.text.trim().isNotEmpty)
          key: _fields[key]!.text.trim(),
      for (final key in ['serving', 'density'])
        key: ?number(_fields[key]!.text),
      'source': 'custom',
      'favorite': _favorite,
      'unit': _base,
      'nutrients': nutrients,
      if (estimated.isNotEmpty) 'estimated': estimated,
    };
    final ok = await j.saveFood(food);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, food);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final f = widget.food;
    TextEditingController field(String key) => _fields.putIfAbsent(key, () {
      final initial = nutrientKeys.contains(key)
          ? (f?['nutrients'][key])
          : (f?[key]);
      return TextEditingController(
        text: initial is num ? _input(initial, j.en) : initial ?? '',
      );
    });
    String? validate(String? value, {bool required = false}) {
      final s = value?.trim() ?? '';
      if (required && s.isEmpty) {
        return j.t('Bitte Namen eingeben.', 'Enter a name.');
      }
      if (s.length > 300) {
        return j.t('Höchstens 300 Zeichen.', 'Up to 300 characters.');
      }
      return null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          f == null
              ? j.t('Neues Lebensmittel', 'Create food')
              : j.t('Lebensmittel ändern', 'Edit food'),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: _insets,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (f != null)
                  _Hint(
                    j.t(
                      'Änderungen gelten für neue Einträge. Vorhandene Einträge behalten ihre Nährwerte.',
                      'Changes apply to new entries. Previous entries keep their nutrition facts.',
                    ),
                  ),
                TextFormField(
                  controller: field('name'),
                  decoration: InputDecoration(labelText: j.t('Name', 'Name')),
                  textInputAction: TextInputAction.next,
                  validator: (s) => validate(s, required: true),
                ),
                _gap,
                TextFormField(
                  controller: field('brand'),
                  decoration: InputDecoration(
                    labelText: j.t('Marke (optional)', 'Brand (optional)'),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: validate,
                ),
                _gap,
                TextFormField(
                  controller: field('barcode'),
                  decoration: const InputDecoration(
                    labelText: 'Barcode (optional)',
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  validator: (s) =>
                      (s ?? '').trim().isEmpty ||
                          RegExp(r'^\d{4,24}$').hasMatch(s!.trim())
                      ? null
                      : j.t(
                          '4 bis 24 Ziffern eingeben.',
                          'Enter 4 to 24 digits.',
                        ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(j.t('Als Favorit speichern', 'Save as favorite')),
                  value: _favorite,
                  onChanged: (v) => setState(() => _favorite = v),
                ),
                SectionTitle(j.t('Bezugsmenge', 'Reference amount')),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'g', label: Text('100 g')),
                    ButtonSegment(value: 'ml', label: Text('100 ml')),
                  ],
                  selected: {_base},
                  onSelectionChanged: (v) => setState(() => _base = v.first),
                ),
                _gap,
                _NumberField(
                  label: j.t(
                    'Portionsgröße (optional)',
                    'Serving size (optional)',
                  ),
                  suffix: _base,
                  optional: true,
                  controller: field('serving'),
                ),
                _gap,
                _NumberField(
                  label: j.t('Dichte (optional)', 'Density (optional)'),
                  suffix: 'g/ml',
                  min: .001,
                  max: 100,
                  optional: true,
                  controller: field('density'),
                ),
                _Hint(
                  j.t(
                    'Die Dichte ermöglicht die Umrechnung von Gramm und Millilitern.',
                    'Density lets you convert between grams and milliliters.',
                  ),
                ),
                _gap,
                Text(
                  j.t('Nährwerte je 100 $_base', 'Nutrition per 100 $_base'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                _Hint(
                  j.t(
                    'Unbekannte Werte leer lassen. Ein Wechsel der Bezugsmenge rechnet die Werte nicht um.',
                    'Leave unknown values blank. Changing the reference amount does not convert values.',
                  ),
                ),
                for (final (de, en, from, to) in _groups) ...[
                  SectionTitle(j.t(de, en)),
                  for (final key in nutrientKeys.getRange(from, to)) ...[
                    _NumberField(
                      label: nutrientName(key, j.en),
                      suffix: nutrientUnit(key),
                      controller: field(key),
                      last: key == nutrientKeys.last,
                      min: 0,
                      max: nutrientMax(key, _base),
                      optional: true,
                    ),
                    _gap,
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _Commit(
        busy: _busy,
        save: () => _save(j),
        remove: f == null ? null : () => _delete(j),
      ),
    );
  }
}
