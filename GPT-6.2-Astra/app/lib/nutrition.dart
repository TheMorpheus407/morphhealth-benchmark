import 'dart:io';
import 'package:flutter/material.dart';
import 'core/nutrition.dart';
import 'shared.dart';

typedef _Row = Map<String, dynamic>;
String _t(BuildContext c, String de, String en) => AppModel.of(c).t(de, en);
String _name(BuildContext c, Nutrient n) => AppModel.of(c).en ? n.en : n.de;
String _fmt(BuildContext c, num? v) {
  if (v == null) return '—';
  final decimals = v != 0 && v.abs() < 0.01 ? 4 : 2;
  final str = v.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.?0+$'), '');
  return AppModel.of(c).en ? str : str.replaceAll('.', ',');
}

String _fieldValue(num? v) => v == null
    ? ''
    : v == v.truncate()
    ? v.truncate().toString()
    : v.toString();
double? _value(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));
bool _valid(String text, {bool positive = false}) {
  final n = _value(text);
  return n != null && n.isFinite && n <= 1e12 && (positive ? n > 0 : n >= 0);
}

String _unit(BuildContext c, String unit) =>
    unit == 'portion' ? _t(c, 'Port.', 'serv.') : unit;
String _meal(BuildContext c, String type) => switch (type) {
  'breakfast' => _t(c, 'Frühstück', 'Breakfast'),
  'lunch' => _t(c, 'Mittagessen', 'Lunch'),
  'dinner' => _t(c, 'Abendessen', 'Dinner'),
  _ => _t(c, 'Snack', 'Snack'),
};
const _green = Color(0xff315c49),
    _sage = Color(0xffe7eee1),
    _blue = Color(0xff375f71);
Widget _heading(BuildContext c, String title) => Padding(
  padding: const EdgeInsets.only(top: 22, bottom: 10),
  child: Text(title, style: Theme.of(c).textTheme.titleLarge),
);
void _message(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
Future<T?> _push<T>(BuildContext c, Widget screen) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => screen));
Widget _bottom(Widget child) => SafeArea(
  top: false,
  child: Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: child,
  ),
);

Future<void> _toggleFavorite(BuildContext context, _Row food) async {
  final m = AppModel.of(context);
  final saved = m
      .rows('foods')
      .where((row) => row['id'] == food['id'])
      .firstOrNull;
  try {
    await m.put('foods', {
      ...saved ?? food,
      'favorite': saved?['favorite'] != true,
    });
  } catch (_) {
    if (context.mounted) {
      _message(
        context,
        m.t(
          'Favorit konnte nicht gespeichert werden.',
          'Could not save the favourite.',
        ),
      );
    }
  }
}

Future<void> addMeal(BuildContext context, String date) async {
  final selected = await _push<_Choice>(context, const _FoodPicker());
  if (selected != null && context.mounted) {
    await _push(context, _MealEditor(date: date, choice: selected));
  }
}

Future<void> addDrink(
  BuildContext context,
  String date, {
  bool caffeine = false,
}) async {
  await _push(
    context,
    _DrinkEditor(date: date, kind: caffeine ? 'caffeine' : 'water'),
  );
}

Future<void> editNutrition(
  BuildContext context,
  String collection,
  Map<String, dynamic> row,
) async {
  if (collection == 'drinks') {
    await _push(
      context,
      _DrinkEditor(date: row['date'], kind: row['kind'], existing: row),
    );
  } else if (collection == 'foods') {
    await _push(context, _FoodEditor(existing: row));
  } else {
    await _push(
      context,
      _MealEditor(
        date: row['date'],
        choice: _Choice(row['food'], row),
        existing: row,
      ),
    );
  }
}

class NutritionPage extends StatefulWidget {
  final String date;
  const NutritionPage({super.key, required this.date});
  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage> {
  late String date = widget.date;
  bool busy = false;
  void move(int delta) {
    final d = DateTime.parse('${date}T00:00:00Z').add(Duration(days: delta));
    if (d.year < 1 || d.year > 9999) return;
    setState(() => date = dateKey(d));
  }

  Future<void> water(int amount) async {
    final m = AppModel.of(context);
    setState(() => busy = true);
    try {
      await m.put('drinks', {
        'id': newId(),
        'date': date,
        'time': nowTime(),
        'kind': 'water',
        'amount': amount,
      });
      if (mounted) {
        _message(
          context,
          m.t('$amount ml Wasser erfasst', '$amount ml water logged'),
        );
      }
    } catch (_) {
      if (mounted) {
        _message(
          context,
          m.t(
            'Wassermenge konnte nicht gespeichert werden.',
            'Could not save the water entry.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t;
    final day = nutritionDay(m.doc, date), totals = day['totals'] as Map;
    final goals = m.settings['goals'] as Map? ?? {};
    final meals = (day['meals'] as List).cast<_Row>(),
        drinks = (day['drinks'] as List).cast<_Row>();
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Ernährung', 'Nutrition')),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            tooltip: t('Tagesziele', 'Daily goals'),
            onPressed: () => _push(context, const _GoalsPage()),
          ),
        ],
      ),
      bottomNavigationBar: _bottom(
        FilledButton.icon(
          onPressed: () => addMeal(context, date),
          icon: const Icon(Icons.add),
          label: Text(t('Essen eintragen', 'Log food')),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 2, 20, 20),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: t('Vorheriger Tag', 'Previous day'),
                onPressed: () => move(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Flexible(
                child: TextButton.icon(
                  onPressed: () async {
                    final d = await pickDay(context, date);
                    if (d != null && mounted) setState(() => date = d);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(displayDate(context, date)),
                ),
              ),
              IconButton(
                tooltip: t('Nächster Tag', 'Next day'),
                onPressed: () => move(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _sage,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.restaurant_menu_rounded,
                      color: _green,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t('Tagesbilanz', 'Daily nutrition'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _green,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${_fmt(context, totals['kcal'])} kcal',
                  style: Theme.of(
                    context,
                  ).textTheme.displaySmall?.copyWith(color: _green),
                ),
                if (goals['kcal'] != null)
                  Text(
                    '${t('Ziel · ', 'Goal · ')}${_fmt(context, goals['kcal'])} kcal',
                  ),
                const Divider(height: 24),
                Wrap(
                  spacing: 22,
                  runSpacing: 10,
                  children: [
                    for (final n in nutrients.skip(1).take(3))
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _name(context, n),
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                          Text(
                            '${_fmt(context, totals[n.key])} g',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _push(context, _DayNutrients(date: date)),
                    icon: const Icon(Icons.list_alt_outlined),
                    label: Text(t('Alle Nährstoffe', 'All nutrients')),
                  ),
                ),
              ],
            ),
          ),
          _heading(context, t('Wasser & Koffein', 'Water & caffeine')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.water_drop_outlined, color: _blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${_fmt(context, totals['water'])} ml${goals['water'] != null ? ' / ${_fmt(context, goals['water'])} ml' : ''}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: t(
                          'Wassermenge eingeben',
                          'Enter water amount',
                        ),
                        onPressed: () => addDrink(context, date),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      for (final ml in [150, 250, 500])
                        ActionChip(
                          label: Text('+ $ml ml'),
                          onPressed: busy ? null : () => water(ml),
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.coffee_outlined),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${t('Koffein', 'Caffeine')} · ${_fmt(context, totals['caffeine'])} mg',
                        ),
                      ),
                      IconButton(
                        tooltip: t('Koffein eintragen', 'Log caffeine'),
                        onPressed: () =>
                            addDrink(context, date, caffeine: true),
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _heading(context, t('Mahlzeiten', 'Meals')),
          if (meals.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                t(
                  'Für diesen Tag ist noch kein Essen eingetragen.',
                  'No food logged for this day yet.',
                ),
              ),
            ),
          for (final meal in mealTypes)
            if (meals.any((r) => r['meal'] == meal)) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
                child: Text(
                  _meal(context, meal),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              for (final r in meals.where((r) => r['meal'] == meal))
                Card(
                  child: ListTile(
                    title: Text(r['food']['name']),
                    subtitle: Text(
                      "${r['time']} · ${_fmt(context, r['amount'])} ${_unit(context, r['unit'])} · ${_fmt(context, r['values']['kcal'])} kcal\n${_name(context, nutrients[1])} ${_fmt(context, r['values']['protein'])} g · ${t('KH', 'Carbs')} ${_fmt(context, r['values']['carbs'])} g · ${t('Fett', 'Fat')} ${_fmt(context, r['values']['fat'])} g",
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => editNutrition(context, 'meals', r),
                  ),
                ),
            ],
          if (drinks.isNotEmpty) ...[
            _heading(context, t('Weitere Einträge', 'Additional entries')),
            for (final r in drinks)
              Card(
                child: ListTile(
                  title: Text(
                    r['kind'] == 'water'
                        ? t('Wasser', 'Water')
                        : t('Zusätzliches Koffein', 'Additional caffeine'),
                  ),
                  subtitle: Text(
                    "${r['time']} · ${_fmt(context, r['amount'])} ${r['kind'] == 'water' ? 'ml' : 'mg'}",
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => editNutrition(context, 'drinks', r),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _DayNutrients extends StatelessWidget {
  final String date;
  const _DayNutrients({required this.date});
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t, day = nutritionDay(m.doc, date);
    return Scaffold(
      appBar: AppBar(title: Text(t('Nährstoffbilanz', 'Nutrient totals'))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            displayDate(context, date),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if ((day['meals'] as List).isNotEmpty)
            Text(
              t(
                'Fehlende Angaben erscheinen als Strich. Teilsummen enthalten nur die erfassten Werte.',
                'A dash means no data. Partial totals include the available values.',
              ),
            ),
          _Values(
            values: day['totals'],
            counts: day['knownCounts'],
            numMeals: (day['meals'] as List).length,
            goals: m.settings['goals'] ?? {},
          ),
        ],
      ),
    );
  }
}

class _Values extends StatelessWidget {
  final Map values, goals;
  final Map? counts;
  final int numMeals;
  const _Values({
    required this.values,
    this.counts,
    this.numMeals = 0,
    this.goals = const {},
  });
  @override
  Widget build(BuildContext c) {
    final t = AppModel.of(c).t;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (title, group) in [
          (t('Nährwerte', 'Nutrition facts'), nutrients.take(10)),
          (t('Vitamine', 'Vitamins'), nutrients.skip(10).take(13)),
          (t('Mineralstoffe', 'Minerals'), nutrients.skip(23)),
        ]) ...[
          _heading(c, title),
          for (final n in group)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: Theme.of(c).dividerColor.withValues(alpha: .32),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(child: Text(_name(c, n))),
                  Flexible(
                    child: Text(
                      [
                        '${_fmt(c, values[n.key])} ${n.unit}',
                        if (goals[n.key] != null)
                          '${t('Ziel', 'Goal')} ${_fmt(c, goals[n.key])} ${n.unit}',
                        if (counts != null &&
                            values[n.key] != null &&
                            counts![n.key] < numMeals)
                          t('Teilsumme', 'Partial total'),
                      ].join('\n'),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _GoalsPage extends StatefulWidget {
  const _GoalsPage();
  @override
  State<_GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<_GoalsPage> {
  final form = GlobalKey<FormState>();
  late final fields = <String, TextEditingController>{
    for (final k in goalKeys)
      k: TextEditingController(
        text: _fieldValue((AppModel.of(context).settings['goals'] as Map?)?[k]),
      ),
  };
  bool busy = false;
  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final m = AppModel.of(c), t = m.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('Tagesziele', 'Daily goals'))),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              t(
                'Trage die Tagesziele ein, die du verfolgen möchtest. Leere Felder entfernen das jeweilige Ziel.',
                'Enter the daily goals you want to track. Clear a field to remove its goal.',
              ),
            ),
            const SizedBox(height: 18),
            for (final k in goalKeys)
              _NumberBox(
                label: k == 'water'
                    ? t('Wasser', 'Water')
                    : _name(c, nutrients.firstWhere((n) => n.key == k)),
                unit: k == 'water'
                    ? 'ml'
                    : k == 'kcal'
                    ? 'kcal'
                    : 'g',
                controller: fields[k]!,
                optional: true,
                positive: true,
              ),
          ],
        ),
      ),
      bottomNavigationBar: _bottom(
        FilledButton(
          onPressed: busy
              ? null
              : () async {
                  final invalid = fields.values.any(
                    (v) =>
                        v.text.trim().isNotEmpty &&
                        !_valid(v.text, positive: true),
                  );
                  if (!form.currentState!.validate() || invalid) {
                    _message(
                      c,
                      t(
                        'Bitte prüfe deine Zielwerte.',
                        'Please check your goals.',
                      ),
                    );
                    return;
                  }
                  setState(() => busy = true);
                  try {
                    await m.preferences({
                      'goals': {
                        for (final e in fields.entries)
                          if (e.value.text.trim().isNotEmpty)
                            e.key: _value(e.value.text),
                      },
                    });
                    if (c.mounted) Navigator.pop(c);
                  } catch (_) {
                    if (c.mounted) {
                      _message(
                        c,
                        t('Speichern fehlgeschlagen.', 'Could not save.'),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          child: Text(t('Ziele speichern', 'Save goals')),
        ),
      ),
    );
  }
}

class _Choice {
  final _Row food;
  final _Row? repeat;
  _Choice(this.food, [this.repeat]);
}

class _FoodPicker extends StatefulWidget {
  const _FoodPicker();
  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  final query = TextEditingController();
  String source = 'library', localQuery = '', filter = 'all', submitted = '';
  bool byBarcode = false, busy = false, failed = false, hasSearched = false;
  int page = 1, count = 0, generation = 0;
  String failureMessage = '';
  List<_Row> results = [];
  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> search(int p) async {
    final m = AppModel.of(context);
    final q = query.text.trim();
    if (q.isEmpty) {
      _message(context, m.t('Suchbegriff eingeben', 'Enter a search term'));
      return;
    }
    if (q.length > 300) {
      _message(
        context,
        m.t(
          'Der Suchbegriff darf bis zu 300 Zeichen enthalten.',
          'Use up to 300 characters for your search.',
        ),
      );
      return;
    }
    if (byBarcode && !RegExp(r'^\d{4,32}$').hasMatch(q)) {
      _message(
        context,
        m.t(
          'Gib eine Barcode-Nummer mit 4 bis 32 Ziffern ein.',
          'Enter a barcode number with 4 to 32 digits.',
        ),
      );
      return;
    }
    final seq = ++generation;
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      failed = false;
      hasSearched = true;
      results = [];
      count = 0;
      submitted = q;
      page = p;
    });
    try {
      final api = FoodApi(m.foodBase, m.foodAgent);
      final found = <_Row>[];
      int total = 0;
      if (byBarcode) {
        final one = await api.lookup(q);
        if (one != null) found.add(one);
        total = found.length;
      } else {
        final data = await api.search(q, p);
        found.addAll((data['products'] as List).cast<_Row>());
        total = data['count'];
      }
      if (mounted && seq == generation) {
        setState(() {
          results = found;
          count = total;
        });
      }
    } catch (error) {
      if (mounted && seq == generation) {
        setState(() {
          failed = true;
          failureMessage = switch (error) {
            HttpException(message: 'Open Food Facts HTTP 429') => m.t(
              'Zu viele Anfragen. Versuche die Suche in einer Minute erneut.',
              'Too many requests. Try searching again in a minute.',
            ),
            FormatException() => m.t(
              'Die Produktdaten konnten nicht gelesen werden. Versuche es später erneut.',
              'The product data could not be read. Please try again later.',
            ),
            _ => m.t(
              'Die Suche ist momentan nicht erreichbar. Prüfe deine Verbindung und versuche es erneut.',
              'Search is currently unavailable. Check your connection and try again.',
            ),
          };
        });
      }
    } finally {
      if (mounted && seq == generation) setState(() => busy = false);
    }
  }

  void reset() {
    generation++;
    busy = false;
    failed = false;
    hasSearched = false;
    results = [];
    count = 0;
    page = 1;
    submitted = '';
    query.clear();
    localQuery = '';
  }

  Widget foodTile(_Row food, {_Row? repeat}) {
    final m = AppModel.of(context), t = m.t;
    final saved = m
            .rows('foods')
            .where((r) => r['id'] == food['id'])
            .firstOrNull,
        fav = saved?['favorite'] == true;
    return Card(
      child: ListTile(
        title: Text(food['name']),
        subtitle: Text(
          [
            if (repeat != null)
              '${_fmt(context, repeat['amount'])} ${_unit(context, repeat['unit'])} · ${_meal(context, repeat['meal'])}',
            if (repeat == null && food['brand'] != null)
              food['brand'] as String,
            if (repeat == null)
              '${_fmt(context, food['nutrients']['kcal'])} kcal / 100 ${food['baseUnit']}',
            if (repeat != null) displayDate(context, repeat['date']),
          ].join(' · '),
        ),
        trailing: IconButton(
          tooltip: fav
              ? t('Aus Favoriten entfernen', 'Remove from favourites')
              : t('Als Favorit merken', 'Add to favourites'),
          icon: Icon(
            fav ? Icons.star_rounded : Icons.star_border_rounded,
            color: _green,
          ),
          onPressed: () => _toggleFavorite(context, food),
        ),
        onTap: () => Navigator.pop(context, _Choice(food, repeat)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context),
        t = m.t,
        online = m.settings['online'] == true;
    final items = <Widget>[];
    if (source == 'library') {
      final normalized = localQuery.trim().toLowerCase();
      bool matches(_Row f) =>
          normalized.isEmpty ||
          [f['name'], f['brand'], f['barcode']].whereType<String>().any(
            (s) => s.toLowerCase().contains(normalized),
          );
      items.add(
        OutlinedButton.icon(
          icon: const Icon(Icons.add),
          label: Text(t('Eigenes Lebensmittel', 'Create custom food')),
          onPressed: () async {
            final food = await _push<_Row>(context, const _FoodEditor());
            if (food != null && context.mounted) {
              Navigator.pop(context, _Choice(food));
            }
          },
        ),
      );
      items.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: TextField(
            controller: query,
            onChanged: (v) => setState(() => localQuery = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: t('Sammlung durchsuchen', 'Search your library'),
            ),
          ),
        ),
      );
      items.add(
        Wrap(
          spacing: 6,
          children: [
            for (final (v, label) in [
              ('all', t('Sammlung', 'Library')),
              ('favorite', t('Favoriten', 'Favourites')),
              ('recent', t('Wiederholen', 'Repeat')),
            ])
              ChoiceChip(
                selected: filter == v,
                label: Text(label),
                onSelected: (_) => setState(() => filter = v),
              ),
          ],
        ),
      );
      if (filter == 'recent') {
        final recent = m.rows('meals').where((r) => matches(r['food'])).toList()
          ..sort(
            (a, b) => '${b['date']} ${b['time']}'.compareTo(
              '${a['date']} ${a['time']}',
            ),
          );
        if (recent.isEmpty) {
          items.add(
            _empty(
              t(
                'Keine passenden Verzehreinträge.',
                'No matching food entries.',
              ),
            ),
          );
        }
        return _layout(
          items,
          recent.length,
          (i) => foodTile(recent[i]['food'], repeat: recent[i]),
        );
      }
      final foods =
          m
              .rows('foods')
              .where(
                (f) =>
                    matches(f) &&
                    (filter != 'favorite' || f['favorite'] == true),
              )
              .toList()
            ..sort(
              (a, b) => (a['name'] as String).toLowerCase().compareTo(
                (b['name'] as String).toLowerCase(),
              ),
            );
      if (foods.isEmpty) {
        items.add(
          _empty(
            filter == 'favorite'
                ? t(
                    'Mit dem Stern speicherst du deine Favoriten.',
                    'Use the star to save your favourites.',
                  )
                : t(
                    'Keine Lebensmittel in deiner Auswahl. Lege ein eigenes an oder suche bei Open Food Facts.',
                    'No foods in this selection. Create a food or search Open Food Facts.',
                  ),
          ),
        );
      }
      return _layout(items, foods.length, (i) => foodTile(foods[i]));
    }
    if (!online) {
      items.add(
        _empty(
          t(
            'Für die Suche wird dein Suchbegriff oder die eingegebene Barcode-Nummer an Open Food Facts übertragen.',
            'Searching sends your query or the entered barcode number to Open Food Facts.',
          ),
        ),
      );
      items.add(
        FilledButton.icon(
          onPressed: () => updatePreferences(context, {'online': true}),
          icon: const Icon(Icons.public),
          label: Text(t('Online-Suche aktivieren', 'Enable online search')),
        ),
      );
    } else {
      items.add(
        Wrap(
          spacing: 8,
          children: [
            for (final (barcode, label) in [
              (false, t('Produktname', 'Product name')),
              (true, 'Barcode'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: byBarcode == barcode,
                onSelected: (_) => setState(() {
                  byBarcode = barcode;
                  reset();
                }),
              ),
          ],
        ),
      );
      items.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: TextField(
            controller: query,
            keyboardType: byBarcode ? TextInputType.number : TextInputType.text,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => search(1),
            decoration: InputDecoration(
              labelText: byBarcode
                  ? t('Barcode-Nummer', 'Barcode number')
                  : t('Lebensmittel suchen', 'Find food'),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search),
                tooltip: t('Suchen', 'Search'),
                onPressed: () => search(1),
              ),
            ),
          ),
        ),
      );
      items.add(
        Text(
          t(
            'Produktdaten von Open Food Facts · ODbL',
            'Product data from Open Food Facts · ODbL',
          ),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
      if (busy) {
        items.add(
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: LinearProgressIndicator(),
          ),
        );
      }
      if (failed) items.add(_empty(failureMessage));
      if (hasSearched && !busy && !failed && results.isEmpty) {
        items.add(
          _empty(
            byBarcode
                ? t(
                    'Zu dieser Barcode-Nummer gibt es kein Produkt.',
                    'No product was found for this barcode.',
                  )
                : t('Keine Produkte gefunden.', 'No products found.'),
          ),
        );
      }
      if (!busy &&
          !failed &&
          hasSearched &&
          !byBarcode &&
          (page > 1 || count > 20)) {
        items.add(
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: t('Vorherige Seite', 'Previous page'),
                onPressed: page == 1
                    ? null
                    : () {
                        query.text = submitted;
                        search(page - 1);
                      },
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  '${t('Seite', 'Page')} $page · $count ${t('Treffer', 'results')}',
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                tooltip: t('Nächste Seite', 'Next page'),
                onPressed: page * 20 >= count
                    ? null
                    : () {
                        query.text = submitted;
                        search(page + 1);
                      },
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        );
      }
    }
    return _layout(items, results.length, (i) => foodTile(results[i]));
  }

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Text(text),
  );
  Widget _layout(List<Widget> lead, int length, Widget Function(int) tile) {
    final t = AppModel.of(context).t;
    final tabs = Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: SegmentedButton<String>(
        showSelectedIcon: false,
        segments: [
          ButtonSegment(
            value: 'library',
            icon: const Icon(Icons.bookmarks_outlined),
            label: Text(t('Lokal', 'Local')),
          ),
          const ButtonSegment(
            value: 'online',
            icon: Icon(Icons.public),
            label: Text('Open Food Facts'),
          ),
        ],
        selected: {source},
        onSelectionChanged: (v) => setState(() {
          source = v.first;
          reset();
        }),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(t('Lebensmittel wählen', 'Choose food'))),
      body: ListView.builder(
        key: ValueKey(source),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        itemCount: 1 + lead.length + length,
        itemBuilder: (c, i) => i == 0
            ? tabs
            : i <= lead.length
            ? lead[i - 1]
            : tile(i - 1 - lead.length),
      ),
    );
  }
}

class _NumberBox extends StatelessWidget {
  final String label, unit;
  final TextEditingController controller;
  final bool optional, positive;
  final ValueChanged<String>? onChanged;
  const _NumberBox({
    required this.label,
    required this.unit,
    required this.controller,
    this.optional = false,
    this.positive = false,
    this.onChanged,
  });
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label, suffixText: unit),
      validator: (s) =>
          (optional && (s ?? '').trim().isEmpty) ||
              _valid(s ?? '', positive: positive)
          ? null
          : _t(c, 'Gültige Menge eingeben', 'Enter a valid amount'),
    ),
  );
}

class _FoodEditor extends StatefulWidget {
  final _Row? existing;
  const _FoodEditor({this.existing});
  @override
  State<_FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<_FoodEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.existing?['name'] ?? '');
  late final portion = TextEditingController(
    text: _fieldValue(widget.existing?['portion']),
  );
  late final fields = {
    for (final n in nutrients)
      n.key: TextEditingController(
        text: _fieldValue(widget.existing?['nutrients'][n.key]),
      ),
  };
  late String unit = widget.existing?['baseUnit'] ?? 'g';
  bool busy = false;
  @override
  void dispose() {
    name.dispose();
    portion.dispose();
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final m = AppModel.of(context);
    final invalid = fields.entries
        .where((e) => e.value.text.trim().isNotEmpty && !_valid(e.value.text))
        .firstOrNull;
    if (name.text.trim().isEmpty ||
        invalid != null ||
        (portion.text.trim().isNotEmpty &&
            !_valid(portion.text, positive: true))) {
      form.currentState!.validate();
      final label = invalid == null
          ? (name.text.trim().isEmpty
                ? m.t('Name', 'Name')
                : m.t('Portionsgröße', 'Serving size'))
          : _name(context, nutrients.firstWhere((n) => n.key == invalid.key));
      _message(context, m.t('Eingabe prüfen · ', 'Check value · ') + label);
      return;
    }
    final row = <String, dynamic>{
      ...?widget.existing,
      'id': widget.existing?['id'] ?? newId(),
      'source': 'custom',
      'baseUnit': unit,
      'name': name.text.trim(),
      'nutrients': {
        for (final e in fields.entries)
          if (e.value.text.trim().isNotEmpty) e.key: _value(e.value.text),
      },
      if (portion.text.trim().isNotEmpty) 'portion': _value(portion.text),
    };
    if (portion.text.trim().isEmpty) row.remove('portion');
    setState(() => busy = true);
    try {
      await m.put('foods', row);
      if (mounted) Navigator.pop(context, row);
    } catch (_) {
      if (mounted) {
        _message(context, m.t('Speichern fehlgeschlagen.', 'Could not save.'));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final t = AppModel.of(c).t;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? t('Eigenes Lebensmittel', 'Custom food')
              : t('Lebensmittel bearbeiten', 'Edit food'),
        ),
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: name,
              decoration: InputDecoration(
                labelText: t('Name des Lebensmittels', 'Food name'),
              ),
              validator: (v) => (v ?? '').trim().isEmpty
                  ? t('Name eingeben', 'Enter a name')
                  : null,
            ),
            _heading(c, t('Bezugsmenge', 'Reference amount')),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'g', label: Text('100 g')),
                ButtonSegment(value: 'ml', label: Text('100 ml')),
              ],
              selected: {unit},
              onSelectionChanged: (s) => setState(() => unit = s.first),
            ),
            const SizedBox(height: 16),
            _NumberBox(
              controller: portion,
              label: t('Portionsgröße (optional)', 'Serving size (optional)'),
              unit: unit,
              positive: true,
              optional: true,
            ),
            _heading(c, t('Nährwerte je 100 $unit', 'Nutrients per 100 $unit')),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                t('Lass unbekannte Werte frei.', 'Leave unknown values blank.'),
              ),
            ),
            for (final n in nutrients.take(4))
              _NumberBox(
                controller: fields[n.key]!,
                label: _name(c, n),
                unit: n.unit,
                optional: true,
              ),
            for (final (title, group) in [
              (
                t('Weitere Nährwerte', 'Additional nutrients'),
                nutrients.skip(4).take(6),
              ),
              (t('Vitamine', 'Vitamins'), nutrients.skip(10).take(13)),
              (t('Mineralstoffe', 'Minerals'), nutrients.skip(23)),
            ])
              ExpansionTile(
                maintainState: true,
                title: Text(title),
                tilePadding: EdgeInsets.zero,
                children: [
                  for (final n in group)
                    _NumberBox(
                      controller: fields[n.key]!,
                      label: _name(c, n),
                      unit: n.unit,
                      optional: true,
                    ),
                ],
              ),
          ],
        ),
      ),
      bottomNavigationBar: _bottom(
        FilledButton(
          onPressed: busy ? null : save,
          child: Text(t('Lebensmittel speichern', 'Save food')),
        ),
      ),
    );
  }
}

class _When extends StatelessWidget {
  final String date, time;
  final ValueChanged<String> changeDate, changeTime;
  const _When(this.date, this.time, this.changeDate, this.changeTime);
  @override
  Widget build(BuildContext context) {
    final t = AppModel.of(context).t;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final value = await pickDay(context, date);
            if (context.mounted && value != null) changeDate(value);
          },
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(displayDate(context, date)),
          style: OutlinedButton.styleFrom(
            visualDensity: VisualDensity.standard,
          ),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final value = await pickClock(context, time);
            if (context.mounted && value != null) changeTime(value);
          },
          icon: const Icon(Icons.schedule, size: 18),
          label: Semantics(
            label: t('Uhrzeit $time', 'Time $time'),
            child: Text(time),
          ),
        ),
      ],
    );
  }
}

Future<bool> _confirmDelete(BuildContext c) async {
  final t = AppModel.of(c).t;
  return await showDialog<bool>(
        context: c,
        builder: (ctx) => AlertDialog(
          title: Text(t('Eintrag löschen?', 'Delete entry?')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t('Abbrechen', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t('Löschen', 'Delete')),
            ),
          ],
        ),
      ) ??
      false;
}

class _MealEditor extends StatefulWidget {
  final String date;
  final _Choice choice;
  final _Row? existing;
  const _MealEditor({required this.date, required this.choice, this.existing});
  @override
  State<_MealEditor> createState() => _MealEditorState();
}

class _MealEditorState extends State<_MealEditor> {
  late _Row food = widget.choice.food;
  late String date = widget.date, time = widget.existing?['time'] ?? nowTime();
  late String meal = widget.choice.repeat?['meal'] ?? _defaultMeal();
  late String unit =
      widget.choice.repeat?['unit'] ??
      (food['portion'] != null ? 'portion' : food['baseUnit']);
  late final amount = TextEditingController(
    text: _fieldValue(
      widget.choice.repeat?['amount'] ?? (unit == 'portion' ? 1 : 100),
    ),
  );
  late final portion = TextEditingController(
    text: _fieldValue(food['portion']),
  );
  final form = GlobalKey<FormState>();
  bool busy = false;
  String _defaultMeal() {
    final h = DateTime.now().hour;
    return h < 11
        ? 'breakfast'
        : h < 15
        ? 'lunch'
        : h < 18
        ? 'snack'
        : 'dinner';
  }

  @override
  void dispose() {
    amount.dispose();
    portion.dispose();
    super.dispose();
  }

  _Row snapshot() => {
    ...food,
    if (unit == 'portion' && _valid(portion.text, positive: true))
      'portion': _value(portion.text),
  };
  Future<void> selectFood() async {
    final choice = await _push<_Choice>(context, const _FoodPicker());
    if (choice == null || !mounted) return;
    setState(() {
      food = choice.food;
      unit =
          choice.repeat?['unit'] ??
          (food['portion'] != null ? 'portion' : food['baseUnit']);
      amount.text = _fieldValue(
        choice.repeat?['amount'] ?? (unit == 'portion' ? 1 : 100),
      );
      portion.text = _fieldValue(food['portion']);
      if (choice.repeat != null) meal = choice.repeat!['meal'];
    });
  }

  Future<void> editFood() async {
    final catalog = AppModel.of(
      context,
    ).rows('foods').where((f) => f['id'] == food['id']).firstOrNull;
    final edited = await _push<_Row>(
      context,
      _FoodEditor(existing: catalog ?? food),
    );
    if (edited != null && mounted) {
      setState(() {
        food = edited;
        portion.text = _fieldValue(edited['portion']);
        if (unit != 'portion') unit = edited['baseUnit'];
      });
    }
  }

  Future<void> save() async {
    if (!_valid(amount.text, positive: true) ||
        (unit == 'portion' && !_valid(portion.text, positive: true))) {
      form.currentState!.validate();
      _message(
        context,
        _t(
          context,
          'Menge und Portionsgröße prüfen.',
          'Check the amount and serving size.',
        ),
      );
      return;
    }
    final m = AppModel.of(context);
    setState(() => busy = true);
    try {
      await m.put('meals', {
        'id': widget.existing?['id'] ?? newId(),
        'date': date,
        'time': time,
        'food': snapshot(),
        'amount': _value(amount.text),
        'unit': unit,
        'meal': meal,
      });
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        _message(context, m.t('Speichern fehlgeschlagen.', 'Could not save.'));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext c) {
    final m = AppModel.of(c), t = m.t;
    final validAmount =
        _valid(amount.text, positive: true) &&
        (unit != 'portion' || _valid(portion.text, positive: true));
    final vals = validAmount
        ? mealNutrients({
            'food': snapshot(),
            'amount': _value(amount.text),
            'unit': unit,
          })
        : <String, double>{};
    final catalog = m
        .rows('foods')
        .where((f) => f['id'] == food['id'])
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? t('Essen eintragen', 'Log food')
              : t('Essen bearbeiten', 'Edit food entry'),
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: t('Eintrag löschen', 'Delete entry'),
              icon: const Icon(Icons.delete_outline),
              onPressed: busy
                  ? null
                  : () async {
                      if (!await _confirmDelete(c) || !c.mounted) return;
                      setState(() => busy = true);
                      try {
                        await m.remove('meals', widget.existing!['id']);
                        if (c.mounted) Navigator.pop(c);
                      } catch (_) {
                        if (c.mounted) {
                          _message(
                            c,
                            t(
                              'Löschen fehlgeschlagen.',
                              'Could not delete the entry.',
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
            ),
        ],
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: _sage,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            food['name'],
                            style: Theme.of(c).textTheme.headlineSmall,
                          ),
                        ),
                        IconButton(
                          tooltip: catalog?['favorite'] == true
                              ? t(
                                  'Aus Favoriten entfernen',
                                  'Remove from favourites',
                                )
                              : t('Als Favorit merken', 'Add to favourites'),
                          onPressed: () => _toggleFavorite(c, food),
                          icon: Icon(
                            catalog?['favorite'] == true
                                ? Icons.star
                                : Icons.star_border,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      [
                        if (food['brand'] != null) food['brand'],
                        food['source'] == 'off'
                            ? 'Open Food Facts · ODbL'
                            : t('Eigenes Lebensmittel', 'Custom food'),
                      ].join(' · '),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                          onPressed: selectFood,
                          child: Text(
                            t('Lebensmittel wechseln', 'Change food'),
                          ),
                        ),
                        if (food['source'] == 'custom')
                          TextButton(
                            onPressed: editFood,
                            child: Text(
                              t('Stammdaten ändern', 'Edit food details'),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            _heading(c, t('Verzehrmenge', 'Amount eaten')),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: food['baseUnit'],
                  label: Text(
                    food['baseUnit'] == 'ml'
                        ? t('Milliliter', 'Millilitres')
                        : t('Gramm', 'Grams'),
                  ),
                ),
                ButtonSegment(
                  value: 'portion',
                  label: Text(t('Portionen', 'Servings')),
                ),
              ],
              selected: {unit},
              onSelectionChanged: (s) => setState(() {
                final next = s.first,
                    p = _value(portion.text),
                    n = _value(amount.text);
                if (p != null && p > 0 && n != null) {
                  amount.text = _fieldValue(
                    double.parse(
                      (next == 'portion' ? n / p : n * p).toStringAsPrecision(
                        10,
                      ),
                    ),
                  );
                } else if (next == 'portion') {
                  amount.text = '1';
                }
                unit = next;
              }),
            ),
            const SizedBox(height: 16),
            _NumberBox(
              label: t('Menge', 'Amount'),
              unit: _unit(c, unit),
              controller: amount,
              positive: true,
              onChanged: (_) => setState(() {}),
            ),
            if (unit == 'portion')
              _NumberBox(
                label: t('Größe einer Portion', 'Size of one serving'),
                unit: food['baseUnit'],
                controller: portion,
                positive: true,
                onChanged: (_) => setState(() {}),
              ),
            _heading(c, t('Mahlzeit', 'Meal')),
            Wrap(
              spacing: 6,
              children: [
                for (final k in mealTypes)
                  ChoiceChip(
                    label: Text(_meal(c, k)),
                    selected: meal == k,
                    onSelected: (_) => setState(() => meal = k),
                  ),
              ],
            ),
            _heading(c, t('Zeitpunkt', 'Date & time')),
            _When(
              date,
              time,
              (v) => setState(() => date = v),
              (v) => setState(() => time = v),
            ),
            _heading(c, t('Nährwerte der Menge', 'Nutrition for this amount')),
            Text(
              '${_fmt(c, vals['kcal'])} kcal · ${t('Protein', 'Protein')} ${_fmt(c, vals['protein'])} g · ${t('KH', 'Carbs')} ${_fmt(c, vals['carbs'])} g · ${t('Fett', 'Fat')} ${_fmt(c, vals['fat'])} g',
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                t('Alle Nährwerte der Menge', 'All nutrients for this amount'),
              ),
              children: [_Values(values: vals)],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                t(
                  "Lebensmittel je 100 ${food['baseUnit']}",
                  "Food per 100 ${food['baseUnit']}",
                ),
              ),
              children: [
                if (food['source'] == 'off')
                  Text(
                    t(
                      'Open Food Facts kann berechnete und geschätzte Werte enthalten.',
                      'Open Food Facts may include calculated and estimated values.',
                    ),
                  ),
                _Values(values: food['nutrients']),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottom(
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: const Icon(Icons.check),
          label: Text(t('Eintrag speichern', 'Save entry')),
        ),
      ),
    );
  }
}

class _DrinkEditor extends StatefulWidget {
  final String date, kind;
  final _Row? existing;
  const _DrinkEditor({required this.date, required this.kind, this.existing});
  @override
  State<_DrinkEditor> createState() => _DrinkEditorState();
}

class _DrinkEditorState extends State<_DrinkEditor> {
  late String date = widget.date, time = widget.existing?['time'] ?? nowTime();
  late final amount = TextEditingController(
    text: _fieldValue(
      widget.existing?['amount'] ?? (widget.kind == 'water' ? 250 : null),
    ),
  );
  final form = GlobalKey<FormState>();
  bool busy = false;
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final m = AppModel.of(c), t = m.t, isWater = widget.kind == 'water';
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isWater
              ? t('Wasser', 'Water')
              : t('Zusätzliches Koffein', 'Additional caffeine'),
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!await _confirmDelete(c) || !c.mounted) return;
                      setState(() => busy = true);
                      try {
                        await m.remove('drinks', widget.existing!['id']);
                        if (c.mounted) Navigator.pop(c);
                      } catch (_) {
                        if (c.mounted) {
                          _message(
                            c,
                            t(
                              'Löschen fehlgeschlagen.',
                              'Could not delete the entry.',
                            ),
                          );
                        }
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              tooltip: t('Eintrag löschen', 'Delete entry'),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _NumberBox(
              label: isWater
                  ? t('Wassermenge', 'Water amount')
                  : t('Koffeinmenge', 'Caffeine amount'),
              unit: isWater ? 'ml' : 'mg',
              controller: amount,
              positive: true,
            ),
            _heading(c, t('Zeitpunkt', 'Date & time')),
            _When(
              date,
              time,
              (v) => setState(() => date = v),
              (v) => setState(() => time = v),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottom(
        FilledButton.icon(
          icon: const Icon(Icons.check),
          onPressed: busy
              ? null
              : () async {
                  if (!form.currentState!.validate()) return;
                  setState(() => busy = true);
                  try {
                    await m.put('drinks', {
                      'id': widget.existing?['id'] ?? newId(),
                      'date': date,
                      'time': time,
                      'amount': _value(amount.text),
                      'kind': widget.kind,
                    });
                    if (c.mounted) Navigator.pop(c);
                  } catch (_) {
                    if (c.mounted) {
                      _message(
                        c,
                        t('Speichern fehlgeschlagen.', 'Could not save.'),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => busy = false);
                  }
                },
          label: Text(t('Eintrag speichern', 'Save entry')),
        ),
      ),
    );
  }
}
