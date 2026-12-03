import 'package:flutter/material.dart';

import '../core/cycle.dart';
import '../core/food_api.dart';
import '../core/model.dart';
import '../core/nutrients.dart';
import 'app_state.dart';
import 'common.dart';
import 'top_actions.dart';

class NutritionScreen extends StatelessWidget {
  final AppState state;

  const NutritionScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l = state.l10n;
    final day = state.selectedDay;
    final summary = state.repo.daySummary(day);
    final recent = _recentFoods(state);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('nutritionTitle')),
        actions: [
          TopActions(state: state),
          IconButton(
            tooltip: l.t('editGoals'),
            icon: const Icon(Icons.flag_outlined),
            onPressed: () => _editGoals(context, state),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _pickFood(context, state),
        tooltip: l.t('addEntry'),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          DayNavigator(
            day: day,
            l: l,
            onPrevious: () => state.selectDay(addDays(day, -1)),
            onNext: () => state.selectDay(addDays(day, 1)),
            onToday: () => state.selectDay(dateKey(DateTime.now())),
          ),
          SectionCard(
            title: l.t('dailyTotals'),
            trailing: TextButton(
              onPressed: () {
                state.showAllNutrients = !state.showAllNutrients;
                state.refresh();
              },
              child: Text(state.showAllNutrients
                  ? l.t('hideAllNutrients')
                  : l.t('showAllNutrients')),
            ),
            children: [
              NutrientGrid(
                values: summary.totals,
                l: l,
                showAll: state.showAllNutrients,
              ),
              const SizedBox(height: 10),
              ProgressRow(
                label: l.nutrient('kcal'),
                value: summary.totals['kcal'] ?? 0,
                goal: state.settings.goalKcal,
                unit: 'kcal',
              ),
              ProgressRow(
                label: l.nutrient('protein_g'),
                value: summary.totals['protein_g'] ?? 0,
                goal: state.settings.goalProteinG,
                unit: 'g',
              ),
              ProgressRow(
                label: l.nutrient('carbs_g'),
                value: summary.totals['carbs_g'] ?? 0,
                goal: state.settings.goalCarbsG,
                unit: 'g',
              ),
              ProgressRow(
                label: l.nutrient('fat_g'),
                value: summary.totals['fat_g'] ?? 0,
                goal: state.settings.goalFatG,
                unit: 'g',
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: '${l.t('water')} / ${l.t('caffeine')}',
            children: [
              ProgressRow(
                label: l.t('water'),
                value: summary.waterMl,
                goal: state.settings.goalWaterMl,
                unit: 'ml',
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final amount in [100, 200, 250, 500])
                    ActionChip(
                      label: Text('+$amount ml'),
                      onPressed: () => state.addWater(WaterEntry(
                        id: newId('water'),
                        amountMl: amount.toDouble(),
                        at: _stamp(state.selectedDay),
                      )),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.edit, size: 18),
                    label: Text(l.t('add')),
                    onPressed: () => _editWater(context, state, summary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l.t('caffeine')}: ${fmt(summary.caffeineMg)} mg',
                    ),
                  ),
                  TextButton(
                    onPressed: () => _editCaffeine(context, state, summary),
                    child: Text(l.t('add')),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final meal in const ['breakfast', 'lunch', 'dinner', 'snack'])
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SectionCard(
                title: l.meal(meal),
                trailing: IconButton(
                  tooltip: l.t('add'),
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _pickFood(context, state, meal: meal),
                ),
                children: summary.entries
                        .where((e) => e['meal'] == meal)
                        .isEmpty
                    ? [Text(l.t('noData'))]
                    : [
                        for (final entry in summary.entries
                            .where((e) => e['meal'] == meal))
                          _entryTile(context, state, entry),
                      ],
              ),
            ),
          if (recent.isNotEmpty)
            SectionCard(
              title: l.t('recent'),
              children: [
                for (final food in recent)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.restaurant_menu_outlined),
                    title: Text(food.name),
                    subtitle: Text(
                        '${fmt(food.per100g['kcal'] ?? 0, 0)} kcal / 100 g'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: l.t('editFood'),
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () async {
                            final edited = await showDialog<FoodItem>(
                              context: context,
                              builder: (context) => FoodEditorDialog(
                                  state: state, food: food),
                            );
                            if (edited != null) await state.updateFood(edited);
                          },
                        ),
                        IconButton(
                          tooltip: l.t('markAsFav'),
                          icon: Icon(
                            food.favorite ? Icons.star : Icons.star_border,
                          ),
                          onPressed: () => state.toggleFavorite(food.id),
                        ),
                      ],
                    ),
                    onTap: () => showConsumptionEditor(context, state, food: food),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _entryTile(
      BuildContext context, AppState state, Map<String, Object?> entry) {
    final l = state.l10n;
    final nutrients = entry['nutrients'] as Map<String, Object?>;
    return ListTile(
      dense: true,
      leading: const Icon(Icons.circle, size: 10),
      title: Text(entry['name'] as String),
      subtitle: Text(
        '${fmt(entry['amount'] as double)} ${entry['unit']} · '
        '${timeOf(entry['at'] as String)} · '
        '${fmt((nutrients['kcal'] as num?)?.toDouble() ?? 0, 0)} kcal',
      ),
      trailing: IconButton(
        tooltip: l.t('logAgain'),
        icon: const Icon(Icons.replay),
        onPressed: () {
          final food = state.repo.foodById(entry['food_id'] as String);
          if (food != null) showConsumptionEditor(context, state, food: food);
        },
      ),
      onTap: () {
        final consumption = state.repo.data.consumptions
            .where((e) => e.id == entry['id'])
            .firstOrNull;
        if (consumption != null) {
          showConsumptionEditor(context, state, entry: consumption);
        }
      },
    );
  }
}

List<FoodItem> _recentFoods(AppState state) {
  final used = <String>{};
  final result = <FoodItem>[];
  for (final entry in state.repo.data.consumptions.reversed) {
    if (used.add(entry.foodId)) {
      final food = state.repo.foodById(entry.foodId);
      if (food != null) result.add(food);
    }
    if (result.length >= 8) break;
  }
  for (final food in state.repo.data.foods.where((f) => f.favorite)) {
    if (used.add(food.id)) result.add(food);
  }
  return result;
}

String _stamp(String day) {
  final now = DateTime.now();
  if (day == dateKey(now)) return now.toIso8601String();
  return '${day}T12:00:00';
}

Future<void> _pickFood(BuildContext context, AppState state,
    {String meal = 'snack'}) async {
  final l = state.l10n;
  final choice = await showModalBottomSheet<String>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.search),
            title: Text(l.t('searchOnline')),
            onTap: () => Navigator.pop(context, 'search'),
          ),
          ListTile(
            leading: const Icon(Icons.barcode_reader),
            title: Text(l.t('barcodeLookup')),
            onTap: () => Navigator.pop(context, 'barcode'),
          ),
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(l.t('customFood')),
            onTap: () => Navigator.pop(context, 'custom'),
          ),
          ListTile(
            leading: const Icon(Icons.star_border),
            title: Text(l.t('favorites')),
            onTap: () => Navigator.pop(context, 'favorites'),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case 'search':
      final product = await showDialog<OffProduct>(
        context: context,
        builder: (context) => FoodSearchDialog(state: state),
      );
      if (product != null && context.mounted) {
        await _useProduct(context, state, product, meal);
      }
    case 'barcode':
      final product = await showDialog<OffProduct>(
        context: context,
        builder: (context) => BarcodeDialog(state: state),
      );
      if (product != null && context.mounted) {
        await _useProduct(context, state, product, meal);
      }
    case 'custom':
      final food = await showDialog<FoodItem>(
        context: context,
        builder: (context) => FoodEditorDialog(state: state),
      );
      if (food != null && context.mounted) {
        await state.addFood(food);
        if (context.mounted) {
          await showConsumptionEditor(context, state, food: food, meal: meal);
        }
      }
    case 'favorites':
      final favorites = state.repo.data.foods.where((f) => f.favorite).toList();
      if (favorites.isEmpty) {
        if (context.mounted) showMessage(context, l.t('noData'));
        return;
      }
      final food = await showDialog<FoodItem>(
        context: context,
        builder: (context) => SimpleListDialog<FoodItem>(
          title: l.t('favorites'),
          items: favorites,
          label: (f) => f.name,
        ),
      );
      if (food != null && context.mounted) {
        await showConsumptionEditor(context, state, food: food, meal: meal);
      }
  }
}

Future<void> _useProduct(BuildContext context, AppState state,
    OffProduct product, String meal) async {
  final existing = state.repo.data.foods
      .where((f) => f.barcode == product.barcode && f.source == 'off')
      .firstOrNull;
  final food = existing ?? product.toFoodItem();
  if (existing == null) await state.addFood(food);
  if (context.mounted) {
    await showConsumptionEditor(context, state, food: food, meal: meal);
  }
}

Future<void> showConsumptionEditor(
  BuildContext context,
  AppState state, {
  FoodItem? food,
  ConsumptionEntry? entry,
  String meal = 'snack',
}) async {
  final result = await showDialog<Map<String, Object?>>(
    context: context,
    builder: (context) => EntryEditorDialog(
      state: state,
      food: food ?? state.repo.foodById(entry?.foodId ?? ''),
      entry: entry,
      meal: meal,
    ),
  );
  if (result == null) return;
  final action = result['action'] as String;
  if (action == 'delete' && entry != null) {
    await state.deleteConsumption(entry.id);
  } else if (action == 'save') {
    final updated = ConsumptionEntry(
      id: entry?.id ?? newId('con'),
      foodId: result['food_id'] as String,
      amount: result['amount'] as double,
      unit: result['unit'] as String,
      meal: result['meal'] as String,
      at: result['at'] as String,
    );
    if (entry == null) {
      await state.addConsumption(updated);
    } else {
      await state.updateConsumption(updated);
    }
  }
}

class SimpleListDialog<T> extends StatelessWidget {
  final String title;
  final List<T> items;
  final String Function(T) label;

  const SimpleListDialog({
    super.key,
    required this.title,
    required this.items,
    required this.label,
  });

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: items.length,
            itemBuilder: (context, index) => ListTile(
              dense: true,
              title: Text(label(items[index])),
              onTap: () => Navigator.pop(context, items[index]),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
        ],
      );
}

class FoodSearchDialog extends StatefulWidget {
  final AppState state;
  const FoodSearchDialog({super.key, required this.state});

  @override
  State<FoodSearchDialog> createState() => _FoodSearchDialogState();
}

class _FoodSearchDialogState extends State<FoodSearchDialog> {
  final controller = TextEditingController();
  FoodSearchResult? result;
  String? error;
  bool busy = false;
  int page = 1;

  Future<void> _search() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final api = FoodApiClient(
        baseUrl: widget.state.settings.foodBaseUrl,
        userAgent: widget.state.settings.foodUserAgent,
      );
      final value = await api.search(controller.text, page: page);
      if (mounted) setState(() => result = value);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.state.l10n;
    return AlertDialog(
      title: Text(l.t('foodSearch')),
      content: SizedBox(
        width: double.maxFinite,
        height: 460,
        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: l.t('searchFood'),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _search(),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                FilledButton(
                  onPressed: busy ? null : _search,
                  child: Text(l.t('search')),
                ),
                const Spacer(),
                IconButton(
                  tooltip: l.t('previousPage'),
                  onPressed: page <= 1 || busy
                      ? null
                      : () {
                          setState(() => page--);
                          _search();
                        },
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('${l.t('resultsPerPage')} $page'),
                IconButton(
                  tooltip: l.t('nextPage'),
                  onPressed: busy || (result != null && page >= result!.pageCount)
                      ? null
                      : () {
                          setState(() => page++);
                          _search();
                        },
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            if (busy) const LinearProgressIndicator(),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
            Expanded(
              child: result == null
                  ? const SizedBox()
                  : result!.products.isEmpty
                      ? Center(child: Text(l.t('noResults')))
                      : ListView.builder(
                          itemCount: result!.products.length,
                          itemBuilder: (context, index) {
                            final product = result!.products[index];
                            return ListTile(
                              dense: true,
                              title: Text(product.name),
                              subtitle: Text(
                                '${product.brand} · '
                                '${fmt(product.per100g['kcal'] ?? 0, 0)} kcal/100 g',
                              ),
                              onTap: () => Navigator.pop(context, product),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('close')),
        ),
      ],
    );
  }
}

class BarcodeDialog extends StatefulWidget {
  final AppState state;
  const BarcodeDialog({super.key, required this.state});

  @override
  State<BarcodeDialog> createState() => _BarcodeDialogState();
}

class _BarcodeDialogState extends State<BarcodeDialog> {
  final controller = TextEditingController();
  bool busy = false;
  String? error;

  Future<void> _lookup() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final api = FoodApiClient(
        baseUrl: widget.state.settings.foodBaseUrl,
        userAgent: widget.state.settings.foodUserAgent,
      );
      final response = await api.lookup(controller.text);
      if (!mounted) return;
      if (response['found'] == true) {
        Navigator.pop(
          context,
          OffProduct.fromJson(response['product'] as Map<String, Object?>),
        );
      } else {
        setState(() => error = widget.state.l10n.t('foodNotFound'));
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.state.l10n;
    return AlertDialog(
      title: Text(l.t('barcodeLookup')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l.t('barcode'),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _lookup(),
          ),
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: busy ? null : _lookup,
          child: Text(l.t('search')),
        ),
      ],
    );
  }
}

class EntryEditorDialog extends StatefulWidget {
  final AppState state;
  final FoodItem? food;
  final ConsumptionEntry? entry;
  final String meal;

  const EntryEditorDialog({
    super.key,
    required this.state,
    this.food,
    this.entry,
    this.meal = 'snack',
  });

  @override
  State<EntryEditorDialog> createState() => _EntryEditorDialogState();
}

class _EntryEditorDialogState extends State<EntryEditorDialog> {
  late String foodId = widget.food?.id ?? '';
  late TextEditingController amount =
      TextEditingController(text: fmt(widget.entry?.amount ?? 1.0));
  late String unit = widget.entry?.unit ?? 'serving';
  late String meal = widget.entry?.meal ?? widget.meal;
  late String at = widget.entry?.at ?? _stamp(widget.state.selectedDay);

  @override
  Widget build(BuildContext context) {
    final l = widget.state.l10n;
    final food = widget.state.repo.data.foods
        .where((f) => f.id == foodId)
        .firstOrNull;
    return AlertDialog(
      title: Text(widget.entry == null ? l.t('addEntry') : l.t('edit')),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(food?.name ?? l.t('selectFood')),
              subtitle: food == null
                  ? null
                  : Text('${fmt(food.per100g['kcal'] ?? 0, 0)} kcal / 100 g'),
              trailing: const Icon(Icons.restaurant),
              onTap: () async {
                final picked = await showDialog<FoodItem>(
                  context: context,
                  builder: (context) => SimpleListDialog<FoodItem>(
                    title: l.t('selectFood'),
                    items: widget.state.repo.data.foods,
                    label: (f) => f.name,
                  ),
                );
                if (picked != null) setState(() => foodId = picked.id);
              },
            ),
            if (food != null)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l.t('per100g')),
                children: [
                  NutrientGrid(values: food.per100g, l: l, showAll: true)
                ],
              ),
            TextField(
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.t('amount')),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final option in ['g', 'ml', 'serving'])
                  ChoiceChip(
                    label: Text(option == 'serving' ? l.t('unitServing') : option),
                    selected: unit == option,
                    onSelected: (_) => setState(() => unit = option),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: meal,
              decoration: InputDecoration(labelText: l.t('meal')),
              items: [
                for (final option in const ['breakfast', 'lunch', 'dinner', 'snack'])
                  DropdownMenuItem(value: option, child: Text(l.meal(option))),
              ],
              onChanged: (value) => setState(() => meal = value ?? 'snack'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: parseDate(at) ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setState(() => at = '${dateKey(picked)}T${timeOf(at)}:00');
                      }
                    },
                    icon: const Icon(Icons.calendar_today),
                    label: Text(at.substring(0, 10)),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () async {
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: int.tryParse(at.substring(11, 13)) ?? 12,
                          minute: int.tryParse(at.substring(14, 16)) ?? 0,
                        ),
                      );
                      if (time != null) {
                        setState(() => at = '${at.substring(0, 10)}'
                            'T${time.hour.toString().padLeft(2, '0')}:'
                            '${time.minute.toString().padLeft(2, '0')}:00');
                      }
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text(timeOf(at)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (widget.entry != null)
          TextButton(
            onPressed: () => Navigator.pop(context, {'action': 'delete'}),
            child: Text(l.t('delete')),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () {
            final value = parseNum(amount.text);
            if (value == null || value <= 0 || foodId.isEmpty) {
              showMessage(context, l.t('invalidNumber'));
              return;
            }
            Navigator.pop(context, {
              'action': 'save',
              'food_id': foodId,
              'amount': value,
              'unit': unit,
              'meal': meal,
              'at': at,
            });
          },
          child: Text(l.t('save')),
        ),
      ],
    );
  }
}

class FoodEditorDialog extends StatefulWidget {
  final AppState state;
  final FoodItem? food;

  const FoodEditorDialog({super.key, required this.state, this.food});

  @override
  State<FoodEditorDialog> createState() => _FoodEditorDialogState();
}

class _FoodEditorDialogState extends State<FoodEditorDialog> {
  late final TextEditingController name =
      TextEditingController(text: widget.food?.name ?? '');
  late final TextEditingController brand =
      TextEditingController(text: widget.food?.brand ?? '');
  late final TextEditingController servingLabel =
      TextEditingController(text: widget.food?.servingLabel ?? '1 Portion');
  late final TextEditingController serving =
      TextEditingController(text: fmt(widget.food?.servingGrams ?? 100));
  late final Map<String, TextEditingController> controllers = {
    for (final def in nutrients)
      def.key: TextEditingController(
        text: fmt(widget.food?.per100g[def.key] ?? 0),
      ),
  };

  @override
  Widget build(BuildContext context) {
    final l = widget.state.l10n;
    return AlertDialog(
      title: Text(widget.food == null ? l.t('addCustomFood') : l.t('editFood')),
      content: SizedBox(
        width: double.maxFinite,
        height: 520,
        child: ListView(
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: l.t('foodName')),
            ),
            TextField(
              controller: brand,
              decoration: InputDecoration(labelText: l.t('brand')),
            ),
            TextField(
              controller: servingLabel,
              decoration: InputDecoration(labelText: l.t('servingLabel')),
            ),
            TextField(
              controller: serving,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l.t('servingGrams')),
            ),
            const SizedBox(height: 12),
            Text(l.t('per100g'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final def in nutrients)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: TextField(
                  controller: controllers[def.key],
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: '${def.label(l.locale)} (${def.unit})',
                    isDense: true,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (name.text.trim().isEmpty) return;
            final values = <String, double>{};
            controllers.forEach((key, controller) {
              values[key] = parseNum(controller.text) ?? 0;
            });
            Navigator.pop(
              context,
              FoodItem(
                id: widget.food?.id ?? newId('food'),
                name: name.text.trim(),
                brand: brand.text.trim(),
                servingLabel: servingLabel.text.trim().isEmpty
                    ? '1 Portion'
                    : servingLabel.text.trim(),
                servingGrams: parseNum(serving.text) ?? 100,
                per100g: values,
                source: widget.food?.source ?? 'custom',
                barcode: widget.food?.barcode ?? '',
                favorite: widget.food?.favorite ?? false,
                createdAt: widget.food?.createdAt ?? DateTime.now().toIso8601String(),
              ),
            );
          },
          child: Text(l.t('save')),
        ),
      ],
    );
  }
}

Future<void> _editWater(
    BuildContext context, AppState state, dynamic summary) async {
  final l = state.l10n;
  final amountController = TextEditingController(text: '250');
  final result = await showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.t('addWater')),
      content: TextField(
        controller: amountController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: 'ml'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, parseNum(amountController.text)),
          child: Text(l.t('save')),
        ),
      ],
    ),
  );
  if (result != null && result > 0) {
    await state.addWater(WaterEntry(
      id: newId('water'),
      amountMl: result,
      at: _stamp(state.selectedDay),
    ));
  }
}

Future<void> _editCaffeine(
    BuildContext context, AppState state, dynamic summary) async {
  final l = state.l10n;
  final amountController = TextEditingController(text: '80');
  final noteController = TextEditingController();
  final result = await showDialog<Map<String, Object?>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.t('addCaffeine')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'mg'),
          ),
          TextField(
            controller: noteController,
            decoration: InputDecoration(labelText: l.t('note')),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            'mg': parseNum(amountController.text),
            'note': noteController.text,
          }),
          child: Text(l.t('save')),
        ),
      ],
    ),
  );
  final mg = result?['mg'] as double?;
  if (mg != null && mg > 0) {
    await state.addCaffeine(CaffeineEntry(
      id: newId('caf'),
      amountMg: mg,
      at: _stamp(state.selectedDay),
      note: result?['note'] as String? ?? '',
    ));
  }
}

Future<void> _editGoals(BuildContext context, AppState state) async {
  final l = state.l10n;
  final controllers = <String, TextEditingController>{
    'water_ml': TextEditingController(text: fmt(state.settings.goalWaterMl, 0)),
    'kcal': TextEditingController(text: fmt(state.settings.goalKcal, 0)),
    'protein_g': TextEditingController(text: fmt(state.settings.goalProteinG, 0)),
    'carbs_g': TextEditingController(text: fmt(state.settings.goalCarbsG, 0)),
    'fat_g': TextEditingController(text: fmt(state.settings.goalFatG, 0)),
  };
  final saved = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.t('editGoals')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final entry in controllers.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: TextField(
                controller: entry.value,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: entry.key == 'water_ml'
                      ? l.t('goalWater')
                      : entry.key == 'kcal'
                          ? l.t('goalKcal')
                          : entry.key == 'protein_g'
                              ? l.t('goalProtein')
                              : entry.key == 'carbs_g'
                                  ? l.t('goalCarbs')
                                  : l.t('goalFat'),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.t('save')),
        ),
      ],
    ),
  );
  if (saved == true) {
    await state.updateSettings(state.settings.copyWith(
      goalWaterMl: parseNum(controllers['water_ml']!.text) ?? 2000,
      goalKcal: parseNum(controllers['kcal']!.text) ?? 2000,
      goalProteinG: parseNum(controllers['protein_g']!.text) ?? 50,
      goalCarbsG: parseNum(controllers['carbs_g']!.text) ?? 250,
      goalFatG: parseNum(controllers['fat_g']!.text) ?? 70,
    ));
  }
}

class DayDetailScreen extends StatelessWidget {
  final AppState state;
  final String day;

  const DayDetailScreen({super.key, required this.state, required this.day});

  @override
  Widget build(BuildContext context) {
    final l = state.l10n;
    final summary = state.repo.daySummary(day);
    final weights = state.repo.data.weights.where((e) => e.date == day).toList();
    final periods = state.repo.data.periods
        .where((p) => day.compareTo(p.start) >= 0 &&
            day.compareTo(p.end ?? p.start) <= 0)
        .toList();
    final symptoms = state.repo.data.symptoms
        .where((e) => dayOf(e.at) == day)
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('${l.t('dayDetail')} · $day')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SectionCard(
            title: '${l.t('food')} / ${l.t('water')} / ${l.t('caffeine')}',
            children: [
              NutrientGrid(values: summary.totals, l: l),
              Text('${l.t('water')}: ${fmt(summary.waterMl)} ml'),
              Text('${l.t('caffeine')}: ${fmt(summary.caffeineMg)} mg'),
              for (final entry in summary.entries)
                Text('· ${entry['name']} — '
                    '${fmt(((entry['nutrients'] as Map<String, Object?>)['kcal'] as num?)?.toDouble() ?? 0, 0)} kcal'),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('sectionCycle'),
            children: periods.isEmpty
                ? [Text(l.t('noData'))]
                : [
                    for (final period in periods)
                      Text('${l.t('flow')}: ${l.flow(period.flow)}'
                          '${period.note.isEmpty ? '' : ' · ${period.note}'}'),
                  ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('sectionWeight'),
            children: weights.isEmpty
                ? [Text(l.t('noData'))]
                : [for (final w in weights) Text('${fmt(w.kg)} kg')],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('sectionSymptoms'),
            children: symptoms.isEmpty
                ? [Text(l.t('noData'))]
                : [
                    for (final s in symptoms)
                      Text('${s.name} · ${s.intensity}/10'
                          '${s.note.isEmpty ? '' : ' · ${s.note}'}'),
                  ],
          ),
        ],
      ),
    );
  }
}
