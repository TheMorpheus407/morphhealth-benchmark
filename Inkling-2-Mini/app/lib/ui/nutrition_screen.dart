import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import 'widgets.dart';
import '../shared/day.dart';
import '../shared/models.dart';
import '../shared/nutrition.dart';
import 'history_screen.dart';
import 'settings_screen.dart';
import 'nutrition_add_screen.dart';

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  String _date = todayString();

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final day = nutritionDay(data, _date, null);
    final settings = data.settings;
    final targets = settings.targets;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('nutrition.title')),
        actions: [
          IconButton(icon: const Icon(Icons.search), tooltip: l10n.t('nav.history'), onPressed: () => pushScreen(context, const HistoryScreen())),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.t('nav.settings'), onPressed: () => pushScreen(context, const SettingsScreen())),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'nutrition-add',
        icon: const Icon(Icons.add),
        label: Text(l10n.t('nutrition.addFood')),
        onPressed: () => _addEntry(context),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 80, top: 8),
        children: [
          DayNavigator(date: _date, onChanged: (d) => setState(() => _date = d)),
          const SizedBox(height: 4),
          _summaryCard(context, day, settings),
          const SizedBox(height: 12),
          _waterAndCaffeineCard(context, day),
          const SizedBox(height: 12),
          if (day.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.restaurant_outlined,
                title: l10n.t('nutrition.empty'),
                subtitle: l10n.t('nutrition.emptyHint'),
              ),
            )
          else ..._meals(context, day),
        ],
      ),
    );
  }

  Widget _summaryCard(BuildContext context, DayNutrition day, dynamic settings) {
    final l10n = context.l10n;
    final totals = day.totals;
    final targets = settings.targets as DailyTargets;
    final kcal = totals['energyKcal'];
    final protein = totals['protein'];
    final carbs = totals['carbs'];
    final fat = totals['fat'];
    final waterProgress = settings.targets.waterMl != null && settings.targets.waterMl! > 0
        ? (day.waterMl / settings.targets.waterMl!).clamp(0.0, 1.5)
        : null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.restaurant_outlined, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(l10n.t('nutrition.total'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                if (kcal != null)
                  Text('${kcal.toStringAsFixed(0)} kcal', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF33675B))),
              ],
            ),
            const SizedBox(height: 10),
            _macroBar(context, 'Protein', protein, targets.proteinG, 'g'),
            _macroBar(context, 'Carbs', carbs, targets.carbsG, 'g'),
            _macroBar(context, 'Fett', fat, targets.fatG, 'g'),
            if (waterProgress != null) ...[
              const SizedBox(height: 6),
              _waterBar(context, waterProgress, day.waterMl, settings.targets.waterMl!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _macroBar(BuildContext context, String label, double? value, int? target, String unit) {
    final ratio = target != null && target > 0 && value != null ? (value / target).clamp(0.0, 1.5) : null;
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text(label, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio == null ? null : ratio.clamp(0.0, 1.0),
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(Theme.of(context).colorScheme.primary),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 74,
          child: Text(
            value != null ? '${value.toStringAsFixed(0)}/${target ?? '—'} $unit' : '—',
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _waterBar(BuildContext context, double progress, int waterMl, int targetMl) {
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text('Wasser', style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation(const Color(0xFF3E8FAA)),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 74,
          child: Text('$waterMl/$targetMl ml', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _waterAndCaffeineCard(BuildContext context, DayNutrition day) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_outlined, size: 18, color: const Color(0xFF3E8FAA)),
                const SizedBox(width: 8),
                Text(l10n.t('day.water'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                const Spacer(),
                TextButton(onPressed: () => _addWater(context, day), child: Text('+ ${l10n.t('nutrition.addWater')}')),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [150, 250, 330, 500].map((ml) => ActionChip(
                label: Text('$ml ml'),
                onPressed: () => _quickAddWater(context, ml),
              )).toList(),
            ),
            const SizedBox(height: 10),
            const Divider(height: 16),
            Row(
              children: [
                Icon(Icons.coffee_outlined, size: 18, color: Theme.of(context).colorScheme.tertiary),
                const SizedBox(width: 8),
                Text(l10n.t('day.caffeine'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(width: 8),
                Text('${day.foodCaffeineMg + day.loggedCaffeineMg} mg', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const Spacer(),
                TextButton(onPressed: () => _addCaffeine(context, day), child: Text('+ ${l10n.t('nutrition.addCaffeine')}')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _meals(BuildContext context, DayNutrition day) {
    final l10n = context.l10n;
    final byMeal = <Meal, List<NutritionEntry>>{};
    for (final e in day.entries) {
      byMeal.putIfAbsent(e.meal, () => []).add(e);
    }
    final mealNames = [Meal.breakfast, Meal.lunch, Meal.dinner, Meal.snack];
    return mealNames
        .where((m) => byMeal.containsKey(m))
        .map((m) {
          final entries = byMeal[m]!;
          final totalKcal = entries.fold<double>(0, (s, e) => s + (e.scaledValues()['energyKcal'] ?? 0.0));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Icon(_mealIcon(m), size: 18, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(l10n.t('nutrition.meals.${_mealName(m)}'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text('${totalKcal.toStringAsFixed(0)} kcal', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  ],
                ),
              ),
              ...entries.map((e) => _entryTile(context, e)),
            ],
          );
        }).toList();
  }

  Widget _entryTile(BuildContext context, NutritionEntry e) {
    final l10n = context.l10n;
    final values = e.scaledValues();
    final kcal = values['energyKcal'];
    final noPortion = e.unit == QuantityUnit.portions && (e.portionSize == null || e.portionSize! <= 0);
    final unitLabel = e.unit == QuantityUnit.grams ? 'g' : e.unit == QuantityUnit.milliliters ? 'ml' : l10n.t('nutrition.foodDetails.servings');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Card(
        child: InkWell(
          onTap: () => pushScreen(context, NutritionAddScreen(date: _date, entry: e, isEdit: true)).then((_) => setState(() {})),
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.foodName, style: const TextStyle(fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(
                        '${e.quantity.toStringAsFixed(e.quantity == e.quantity.roundToDouble() ? 0 : 1)} $unitLabel · ${e.when.time ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                      ),
                      if (noPortion)
                        Text(l10n.t('nutrition.portionNoServing'), style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12)),
                    ],
                  ),
                ),
                if (kcal != null)
                  Text('${kcal.toStringAsFixed(0)} kcal', style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF33675B))),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_horiz),
                  onSelected: (action) => _entryAction(context, action, e),
                  itemBuilder: (ctx) => [
                    PopupMenuItem(value: 'again', child: ListTile(dense: true, leading: const Icon(Icons.repeat, size: 18), title: Text(l10n.t('nutrition.again')))),
                    PopupMenuItem(value: 'edit', child: ListTile(dense: true, leading: const Icon(Icons.edit_outlined, size: 18), title: Text(l10n.t('nutrition.edit')))),
                    PopupMenuItem(value: 'delete', child: ListTile(dense: true, leading: const Icon(Icons.delete_outline, size: 18), title: Text(l10n.t('nutrition.delete'), style: TextStyle(color: Theme.of(context).colorScheme.error)))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _mealIcon(Meal meal) => switch (meal) {
        Meal.breakfast => Icons.wb_sunny_outlined,
        Meal.lunch => Icons.wb_cloudy_outlined,
        Meal.dinner => Icons.nightlight_outlined,
        Meal.snack => Icons.cookie_outlined,
      };

  String _mealName(Meal meal) => switch (meal) {
        Meal.breakfast => 'breakfast',
        Meal.lunch => 'lunch',
        Meal.dinner => 'dinner',
        Meal.snack => 'snack',
      };

  void _entryAction(BuildContext context, String action, NutritionEntry e) {
    final l10n = context.l10n;
    switch (action) {
      case 'again':
        _relog(context, e);
        break;
      case 'edit':
        pushScreen(context, NutritionAddScreen(date: e.when.date, entry: e, isEdit: true)).then((_) => setState(() {}));
        break;
      case 'delete':
        _deleteEntry(context, e);
        break;
    }
  }

  Future<void> _deleteEntry(BuildContext context, NutritionEntry e) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.t('nutrition.delete'),
      message: '${l10n.t('common.delete')}: ${e.foodName}?',
      destructive: true,
    );
    if (ok == true) {
      await context.store.deleteNutritionEntry(e.id);
      showSnack(context, l10n.t('toast.entryDeleted'));
    }
  }

  Future<void> _relog(BuildContext context, NutritionEntry e) async {
    final rng = DateTime.now();
    final now = '${rng.year.toString().padLeft(4, '0')}-${rng.month.toString().padLeft(2, '0')}-${rng.day.toString().padLeft(2, '0')}';
    final newEntry = NutritionEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString() + '_' + e.id.hashCode.toString(),
      foodId: e.foodId,
      foodName: e.foodName,
      foodBrand: e.foodBrand,
      foodBarcode: e.foodBarcode,
      unit: e.unit,
      quantity: e.quantity,
      meal: e.meal,
      when: LocalDateTime(now, _nowTime()),
      per100g: e.per100g,
      portionSize: e.portionSize,
      portionUnit: e.portionUnit,
      createdAt: LocalDateTime(now).toString(),
    );
    await context.store.setNutritionEntry(newEntry);
    showSnack(context, context.l10n.t('toast.fastAdd'));
  }

  String _nowTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _addEntry(BuildContext context) async {
    await pushScreen(context, NutritionAddScreen(date: _date, isEdit: false));
    setState(() {});
  }

  Future<void> _quickAddWater(BuildContext context, int ml) async {
    final now = DateTime.now();
    final log = WaterLog(id: DateTime.now().microsecondsSinceEpoch.toString() + '_w', date: _date, ml: ml, time: _nowTime());
    await context.store.addWater(log);
    showSnack(context, context.l10n.t('toast.waterAdded'));
  }

  Future<void> _addWater(BuildContext context, DayNutrition day) async {
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => _MlInputDialog(initial: 250),
    );
    if (result != null && result > 0) {
      final log = WaterLog(id: DateTime.now().microsecondsSinceEpoch.toString() + '_w', date: _date, ml: result, time: _nowTime());
      await context.store.addWater(log);
      showSnack(context, context.l10n.t('toast.waterAdded'));
    }
  }

  Future<void> _addCaffeine(BuildContext context, DayNutrition day) async {
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => _MgInputDialog(initial: 75),
    );
    if (result != null && result > 0) {
      final log = CaffeineLog(id: DateTime.now().microsecondsSinceEpoch.toString() + '_c', date: _date, mg: result, time: _nowTime());
      await context.store.addCaffeine(log);
      showSnack(context, context.l10n.t('toast.caffeineAdded'));
    }
  }
}

/// Zahlen-Eingabe mit Dialog.
class _MlInputDialog extends StatefulWidget {
  final int initial;

  const _MlInputDialog({required this.initial});

  @override
  State<_MlInputDialog> createState() => _MlInputDialogState();
}

class _MlInputDialogState extends State<_MlInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initial}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('nutrition.water.addTitle')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: l10n.t('nutrition.water.ml'),
          border: const OutlineInputBorder(),
          suffixText: 'ml',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.t('common.cancel'))),
        FilledButton(
          onPressed: () {
            final v = int.tryParse(_controller.text.trim().replaceAll(',', '.'));
            Navigator.pop(context, v);
          },
          child: Text(l10n.t('common.save')),
        ),
      ],
    );
  }
}

class _MgInputDialog extends StatefulWidget {
  final int initial;

  const _MgInputDialog({required this.initial});

  @override
  State<_MgInputDialog> createState() => _MgInputDialogState();
}

class _MgInputDialogState extends State<_MgInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initial}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.t('nutrition.caffeine.addTitle')),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: l10n.t('nutrition.caffeine.mg'),
          border: const OutlineInputBorder(),
          suffixText: 'mg',
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.t('common.cancel'))),
        FilledButton(
          onPressed: () {
            final v = int.tryParse(_controller.text.trim().replaceAll(',', '.'));
            Navigator.pop(context, v);
          },
          child: Text(l10n.t('common.save')),
        ),
      ],
    );
  }
}
