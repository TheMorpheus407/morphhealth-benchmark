import 'package:flutter/material.dart';

import '../ui/common.dart';
import 'food_editors.dart';
import 'food_picker.dart';
import 'widgets.dart';

Future<void> openFoodPicker(
  BuildContext context, {
  String? date,
  String? meal,
}) async {
  final day = date ?? AppState.of(context).date;
  final selected = await pickFood(context);
  if (selected == null || !context.mounted) return;
  return _editIntake(
    context,
    food: selected.food,
    date: day,
    meal: meal,
    template: selected.template,
  );
}

Future<void> _editIntake(
  BuildContext context, {
  required Json food,
  required String date,
  String? meal,
  Json? original,
  Json? template,
}) {
  return openIntakeEditor(
    context,
    food: food,
    date: date,
    meal: meal,
    original: original,
    template: template,
    chooseFood: (context) async =>
        (await pickFood(context, includeRecent: false))?.food,
  );
}

Future<void> openConsumptionEditor(BuildContext context, Json entry) =>
    _editIntake(
      context,
      food: entry['food'] as Json,
      date: entry['date'] as String,
      original: entry,
    );

class NutritionPage extends StatefulWidget {
  const NutritionPage({super.key, required this.onTrends});

  final VoidCallback onTrends;

  @override
  State<NutritionPage> createState() => _NutritionPageState();
}

class _NutritionPageState extends State<NutritionPage> {
  bool _writingWater = false;

  Future<void> _quickWater(int ml) async {
    final state = AppState.of(context);
    setState(() => _writingWater = true);
    final saved = await trackingAction(
      context,
      () => state.put('drinks', {
        'id': newId(),
        'kind': 'water',
        'amount': ml,
        'date': state.date,
        'time': trackingTimeNow(),
      }),
    );
    if (!mounted) return;
    setState(() => _writingWater = false);
    if (saved) {
      message(
        context,
        tr(context, '$ml ml Wasser erfasst.', 'Logged $ml ml water.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final data = state.dayNutrition(state.date);
    final meals = {for (final meal in mealKeys) meal: <Json>[]};
    for (final entry in (data['entries'] as List).cast<Json>()) {
      meals[entry['meal']]!.add(entry);
    }
    final drinks = (data['drinks'] as List).cast<Json>().toList()
      ..sort(_timeOrder);
    final totals = data['totals'] as Json;
    final goals = data['goals'] as Json;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const DayBar(),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => openFoodPicker(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(tr(context, 'Lebensmittel erfassen', 'Log food')),
            ),
            TextButton.icon(
              onPressed: widget.onTrends,
              icon: const Icon(Icons.show_chart_rounded),
              label: Text(tr(context, 'Verlauf', 'Trends')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _DailyTotals(totals: totals, goals: goals),
        const SizedBox(height: 14),
        TrackingPanel(
          color: paleGreen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DailyMetric(
                label: tr(context, 'Wasser', 'Water'),
                amount: data['waterMl'] as num,
                goal: goals['water'] as num?,
                unit: 'ml',
                icon: Icons.water_drop_outlined,
                prominent: true,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 3,
                children: [
                  for (final ml in [250, 500])
                    ActionChip(
                      label: Text('+ $ml ml'),
                      onPressed: _writingWater ? null : () => _quickWater(ml),
                    ),
                  ActionChip(
                    label: Text(tr(context, 'Andere Menge', 'Other amount')),
                    onPressed: () => openDrinkEditor(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.coffee_rounded),
                title: Text(tr(context, 'Koffein', 'Caffeine')),
                subtitle: Text(
                  nutrientAmount(context, totals['caffeine'] ?? 0, 'mg'),
                ),
                trailing: IconButton(
                  tooltip: tr(context, 'Koffein erfassen', 'Log caffeine'),
                  onPressed: () => openDrinkEditor(context, kind: 'caffeine'),
                  icon: const Icon(Icons.add_rounded),
                ),
                onTap: () => openDrinkEditor(context, kind: 'caffeine'),
              ),
              if (drinks.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    tr(
                      context,
                      'Wasser- und Koffeineinträge',
                      'Water and caffeine entries',
                    ),
                  ),
                  children: [
                    for (final entry in drinks)
                      NutritionEntryTile(kind: 'drinks', entry: entry),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TrackingSection(tr(context, 'Mahlzeiten', 'Meals')),
        for (final meal in meals.entries) ...[
          TrackingPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(_mealIcon(meal.key)),
                  title: Text(
                    mealLabel(context, meal.key),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  trailing: IconButton(
                    tooltip: tr(
                      context,
                      'Eintrag hinzufügen · ${mealLabel(context, meal.key)}',
                      'Add to ${mealLabel(context, meal.key)}',
                    ),
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () => openFoodPicker(context, meal: meal.key),
                  ),
                  onTap: meal.value.isEmpty
                      ? () => openFoodPicker(context, meal: meal.key)
                      : null,
                ),
                if (meal.value.isNotEmpty) const Divider(height: 1),
                for (final entry in meal.value..sort(_timeOrder))
                  NutritionEntryTile(kind: 'entries', entry: entry),
              ],
            ),
          ),
          const SizedBox(height: 9),
        ],
      ],
    );
  }
}

IconData _mealIcon(String meal) => switch (meal) {
  'breakfast' => Icons.wb_twilight_rounded,
  'lunch' => Icons.light_mode_outlined,
  'dinner' => Icons.nights_stay_outlined,
  _ => Icons.restaurant_outlined,
};

int _timeOrder(Json a, Json b) =>
    ((a['time'] as String?) ?? '').compareTo((b['time'] as String?) ?? '');

class _DailyTotals extends StatelessWidget {
  const _DailyTotals({required this.totals, required this.goals});

  final Json totals;
  final Json goals;

  @override
  Widget build(BuildContext context) {
    return TrackingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrackingSection(
            tr(context, 'Tagesbilanz', 'Daily totals'),
            action: IconButton(
              tooltip: tr(
                context,
                'Tagesziele verwalten',
                'Manage daily goals',
              ),
              onPressed: () => openNutritionGoals(context),
              icon: const Icon(Icons.tune_rounded),
            ),
          ),
          _DailyMetric(
            label: tr(context, 'Energie', 'Energy'),
            amount: totals['kcal'] as num?,
            goal: goals['kcal'] as num?,
            unit: 'kcal',
            prominent: true,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = MediaQuery.textScalerOf(context).scale(1) > 1.25
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 20) / 3;
              return Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final nutrient in nutrients.skip(1).take(3))
                    SizedBox(
                      width: width,
                      child: _DailyMetric(
                        label: nutrientLabel(context, nutrient),
                        amount: totals[nutrient.key] as num?,
                        goal: goals[nutrient.key] as num?,
                        unit: nutrient.unit,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr(context, 'Alle Nährwerte', 'All nutrients')),
            children: [
              NutrientValues(totals),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  tr(
                    context,
                    'Die Summe enthält die bekannten Werte. — · Ohne Angabe',
                    'Totals include available values. — · No data',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyMetric extends StatelessWidget {
  const _DailyMetric({
    required this.label,
    required this.amount,
    required this.goal,
    required this.unit,
    this.prominent = false,
    this.icon,
  });

  final String label;
  final num? amount;
  final num? goal;
  final String unit;
  final bool prominent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final progress = goal == null || amount == null
        ? null
        : (amount! / goal!).clamp(0.0, 1.0).toDouble();
    final value = nutrientAmount(context, amount, unit);
    final target = goal == null ? '' : nutrientAmount(context, goal, unit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
            ],
            Expanded(child: Text(label, style: styles.bodySmall)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: (prominent ? styles.headlineSmall : styles.titleMedium)
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        if (goal != null) ...[
          const SizedBox(height: 4),
          Text(
            tr(context, 'Ziel $target', 'Goal $target'),
            style: styles.bodySmall,
          ),
          if (progress != null) ...[
            const SizedBox(height: 5),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: progress,
                borderRadius: BorderRadius.circular(8),
                minHeight: 4,
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class NutritionEntryTile extends StatelessWidget {
  const NutritionEntryTile({
    super.key,
    required this.kind,
    required this.entry,
    this.showDate = false,
  });

  final String kind;
  final Json entry;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final drink = kind == 'drinks';
    final water = drink && entry['kind'] == 'water';
    final title = drink
        ? drinkLabel(context, entry['kind'] as String)
        : (entry['food'] as Json)['name'] as String;
    final unit = drink
        ? (water ? 'ml' : 'mg')
        : unitLabel(context, entry['unit'] as String);
    final amount = '${localizedNumber(context, entry['amount'] as num)} $unit';
    final details = [
      amount,
      if (showDate) displayDate(context, entry['date'] as String),
      if (showDate && !drink) mealLabel(context, entry['meal'] as String),
      if (entry['time'] case final String time)
        trackingDisplayTime(context, time),
    ];
    final values = drink
        ? null
        : (entry['nutrients'] as Json? ?? entryNutrients(entry));

    return ListTile(
      leading: Icon(
        drink
            ? (water ? Icons.water_drop_outlined : Icons.coffee_rounded)
            : Icons.restaurant_menu_rounded,
      ),
      title: Text(title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(details.join(' · ')),
          if (values != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  for (final item in nutrients.take(4))
                    Text(
                      item.key == 'kcal'
                          ? nutrientAmount(
                              context,
                              values[item.key] as num?,
                              'kcal',
                            )
                          : '${nutrientLabel(context, item)} '
                                '${nutrientAmount(context, values[item.key] as num?, item.unit)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: drink
          ? () => openDrinkEditor(context, entry: entry)
          : () => openConsumptionEditor(context, entry),
    );
  }
}

Future<void> openDrinkEditor(
  BuildContext context, {
  String? date,
  Json? entry,
  String kind = 'water',
}) {
  return openTrackingPage(
    context,
    _DrinkEditor(
      date: entry?['date'] as String? ?? date ?? AppState.of(context).date,
      kind: entry?['kind'] as String? ?? kind,
      entry: entry,
    ),
  );
}

class _DrinkEditor extends StatefulWidget {
  const _DrinkEditor({required this.date, required this.kind, this.entry});

  final String date;
  final String kind;
  final Json? entry;

  @override
  State<_DrinkEditor> createState() => _DrinkEditorState();
}

class _DrinkEditorState extends State<_DrinkEditor> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  late String _date = widget.date;
  late String? _time = widget.entry == null
      ? trackingTimeNow()
      : widget.entry!['time'] as String?;
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _amount.text = numberInput(context, widget.entry?['amount'] as num?);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    final ok = await trackingAction(context, action);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) return;
    final state = AppState.of(context);
    await _run(
      () => state.put('drinks', {
        'id': widget.entry?['id'] ?? newId(),
        'kind': widget.kind,
        'amount': parseInput(_amount.text)!,
        'date': _date,
        if (_time != null) 'time': _time,
      }),
    );
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    if (!await confirmTrackingDelete(context) || !mounted) return;
    await _run(() => state.remove('drinks', widget.entry!['id'] as String));
  }

  @override
  Widget build(BuildContext context) {
    final water = widget.kind == 'water';
    return TrackingEditor(
      title: widget.entry == null
          ? (water
                ? tr(context, 'Wasser erfassen', 'Log water')
                : tr(context, 'Koffein erfassen', 'Log caffeine'))
          : (water
                ? tr(context, 'Wassereintrag bearbeiten', 'Edit water entry')
                : tr(
                    context,
                    'Koffeineintrag bearbeiten',
                    'Edit caffeine entry',
                  )),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      onDelete: widget.entry == null ? null : _delete,
      children: [
        TrackingNumberField(
          controller: _amount,
          label: tr(context, 'Menge', 'Amount'),
          unit: water ? 'ml' : 'mg',
        ),
        const SizedBox(height: 14),
        TrackingDateTimeFields(
          date: _date,
          onDate: (date) => setState(() => _date = date),
          time: _time,
          onTime: (time) => setState(() => _time = time),
        ),
      ],
    );
  }
}

Future<void> openNutritionGoals(BuildContext context) =>
    openTrackingPage(context, const _NutritionGoals());

class _NutritionGoals extends StatefulWidget {
  const _NutritionGoals();

  @override
  State<_NutritionGoals> createState() => _NutritionGoalsState();
}

class _NutritionGoalsState extends State<_NutritionGoals> {
  final _form = GlobalKey<FormState>();
  final _goals = {for (final goal in goalKeys) goal: TextEditingController()};
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final goals = AppState.of(context).settings['goals'] as Json;
    for (final field in _goals.entries) {
      field.value.text = numberInput(context, goals[field.key] as num?);
    }
  }

  @override
  void dispose() {
    for (final controller in _goals.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) return;
    final state = AppState.of(context);
    final goals = {
      for (final field in _goals.entries)
        if (parseInput(field.value.text) case final double value)
          field.key: value,
    };
    setState(() => _saving = true);
    final ok = await trackingAction(
      context,
      () => state.setSettings({'goals': goals}),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return TrackingEditor(
      title: tr(context, 'Tagesziele', 'Daily goals'),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      children: [
        Text(
          tr(
            context,
            'Tagesziele sind freiwillig. Leere Felder entfernen das jeweilige Ziel.',
            'Daily goals are optional. Clear any field to remove its goal.',
          ),
        ),
        const SizedBox(height: 14),
        TrackingNumberField(
          controller: _goals['water']!,
          label: tr(context, 'Wasser', 'Water'),
          unit: 'ml',
          optional: true,
        ),
        for (final item in nutrients.take(4)) ...[
          const SizedBox(height: 12),
          TrackingNumberField(
            controller: _goals[item.key]!,
            label: nutrientLabel(context, item),
            unit: item.unit,
            optional: true,
          ),
        ],
      ],
    );
  }
}
