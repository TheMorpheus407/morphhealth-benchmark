import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/entry_tiles.dart';
import '../widgets/nutrient_views.dart';
import 'entry_editor_screen.dart';
import 'food_search_screen.dart';
import 'hydration_editors.dart';
import 'record_navigation.dart';

/// Ernährungstagebuch des ausgewählten Tages.
class NutritionScreen extends StatelessWidget {
  const NutritionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Future<void> _addWater(BuildContext context, LocalDate date, double amount) async {
    final l10n = AppLocalizations.of(context);
    final now = controller.app.clock.now();
    await guardSave(
      context,
      () => controller.app.nutrition.addWater(
        date: date,
        time: formatTimeOfDay(TimeOfDay.fromDateTime(now)),
        amountMl: amount,
      ),
      successMessage: l10n.nutritionWaterSaved,
    );
  }

  Future<void> _repeat(BuildContext context, DiaryEntry entry) async {
    await repeatDiaryEntry(context, controller, entry);
  }

  Future<void> _deleteEntry(BuildContext context, DiaryEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.commonDeleteConfirmTitle,
      message: l10n.commonDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    await guardSave(
      context,
      () => controller.app.nutrition.deleteEntry(entry.id),
      successMessage: l10n.entryDeleted,
    );
  }

  void _editEntry(BuildContext context, DiaryEntry entry) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EntryEditorScreen(
          controller: controller,
          date: entry.date,
          entry: entry,
        ),
      ),
    );
  }

  void _addEntry(BuildContext context, LocalDate date, MealType meal) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FoodSearchScreen(
          controller: controller,
          date: date,
          meal: meal,
        ),
      ),
    );
  }

  Widget _goalBar(BuildContext context, DayNutrition day, Nutrient nutrient, Color color) {
    final l10n = AppLocalizations.of(context);
    final goal = day.goals.forNutrient(nutrient);
    if (goal == null || goal <= 0) return const SizedBox.shrink();
    final value = day.totals.valueOf(nutrient);
    return GoalBar(
      label: Labels.nutrient(l10n, nutrient),
      valueText: Fmt.nutrientWithUnit(context, nutrient, value),
      goalText: Fmt.nutrientWithUnit(context, nutrient, goal),
      progress: value / goal,
      color: color,
    );
  }

  Widget _mealCard(
    BuildContext context,
    LocalDate date,
    MealType meal,
    List<DiaryEntry> entries,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final totals = <Nutrient, double>{};
    for (final entry in entries) {
      totals.addInPlace(entry.nutrients);
    }
    final mealName = Labels.meal(l10n, meal);
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ListTile(
            title: Text(
              mealName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: entries.isEmpty
                ? Text(l10n.nutritionMealEmpty)
                : Text(
                    Fmt.nutrientWithUnit(
                      context,
                      Nutrient.energyKcal,
                      totals.valueOf(Nutrient.energyKcal),
                    ),
                  ),
            trailing: IconButton(
              tooltip: l10n.nutritionAddToMeal(mealName),
              icon: const Icon(Icons.add),
              onPressed: () => _addEntry(context, date, meal),
            ),
          ),
          if (entries.isNotEmpty) const Divider(height: 1),
          ...entries.map(
            (entry) => DiaryEntryTile(
              entry: entry,
              onTap: () => _editEntry(context, entry),
              menu: PopupMenuButton<String>(
                tooltip: l10n.commonMenu,
                onSelected: (value) {
                  switch (value) {
                    case 'repeat':
                      _repeat(context, entry);
                    case 'edit':
                      _editEntry(context, entry);
                    case 'delete':
                      _deleteEntry(context, entry);
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'repeat',
                    child: Text(l10n.nutritionEntryRepeat),
                  ),
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Text(l10n.commonEdit),
                  ),
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(l10n.commonDelete),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final nutrition = controller.app.nutrition;
    final day = nutrition.day(date);
    final accent = MorphHealthTheme.areaColor(Area.nutrition, theme.brightness);
    final waterGoal = day.goals.waterMl;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        DateNavigator(
          date: date,
          today: controller.today,
          onChanged: controller.selectDate,
        ),
        const SizedBox(height: 8),
        SectionCard(
          title: l10n.nutritionSummary,
          icon: Icons.restaurant_outlined,
          accent: accent,
          trailing: FilledButton.tonalIcon(
            icon: const Icon(Icons.add),
            label: Text(l10n.nutritionAddEntry),
            onPressed: () => _addEntry(context, date, MealType.snack),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              NutrientSummaryGrid(
                values: day.totals,
                goals: day.goals,
                color: accent,
              ),
              const SizedBox(height: 8),
              for (final nutrient in Nutrient.headline)
                _goalBar(context, day, nutrient, accent),
              if (waterGoal != null && waterGoal > 0)
                GoalBar(
                  label: l10n.nutritionWater,
                  valueText: '${Fmt.number(context, day.waterMl, decimals: 0)} ml',
                  goalText: '${Fmt.number(context, waterGoal, decimals: 0)} ml',
                  progress: day.waterMl / waterGoal,
                  color: accent,
                ),
              const Divider(height: 24),
              KeyValueRow(
                label: l10n.nutritionMeals,
                value: l10n.nutritionEntryCount(day.entries.length),
              ),
              KeyValueRow(
                label: l10n.nutritionWater,
                value: '${Fmt.number(context, day.waterMl, decimals: 0)} ml',
              ),
              KeyValueRow(
                label: l10n.overviewCaffeine,
                value: '${Fmt.number(context, day.caffeineTotalMg, decimals: 0)} mg',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final meal in MealType.ordered) ...<Widget>[
          _mealCard(context, date, meal, day.byMeal[meal] ?? const <DiaryEntry>[]),
          const SizedBox(height: 12),
        ],
        SectionCard(
          title: l10n.nutritionWater,
          icon: Icons.water_drop_outlined,
          accent: accent,
          trailing: TextButton(
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => WaterEditorScreen(
                    controller: controller,
                    date: date,
                  ),
                ),
              );
            },
            child: Text(l10n.nutritionWaterCustom),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: NutritionService.waterQuickAmounts.map((amount) {
                  return ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text('${decimalInput(amount)} ml'),
                    onPressed: () => _addWater(context, date, amount),
                  );
                }).toList(growable: false),
              ),
              if (day.water.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.nutritionWaterEmpty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ...day.water.map(
                  (log) => WaterTile(
                    log: log,
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => WaterEditorScreen(
                            controller: controller,
                            date: date,
                            log: log,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: l10n.nutritionCaffeine,
          icon: Icons.coffee_outlined,
          accent: accent,
          trailing: TextButton(
            onPressed: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => CaffeineEditorScreen(
                    controller: controller,
                    date: date,
                  ),
                ),
              );
            },
            child: Text(l10n.nutritionCaffeineAdd),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              KeyValueRow(
                label: l10n.nutritionCaffeineFromFood,
                value: '${Fmt.number(context, day.caffeineFromFoodMg, decimals: 0)} mg',
              ),
              KeyValueRow(
                label: l10n.nutritionCaffeineExtra,
                value: '${Fmt.number(context, day.caffeineExtraMg, decimals: 0)} mg',
              ),
              KeyValueRow(
                label: l10n.nutritionCaffeineTotal,
                value: '${Fmt.number(context, day.caffeineTotalMg, decimals: 0)} mg',
                valueStyle: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (day.caffeine.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.nutritionCaffeineEmpty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              else
                ...day.caffeine.map(
                  (log) => CaffeineTile(
                    log: log,
                    onTap: () {
                      Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => CaffeineEditorScreen(
                            controller: controller,
                            date: date,
                            log: log,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: l10n.nutritionNutrientsFull,
          icon: Icons.science_outlined,
          accent: accent,
          child: day.entries.isEmpty
              ? EmptyHint(text: l10n.nutritionNoEntries)
              : NutrientGroupList(
                  values: day.totals,
                  coverage: day.coverage,
                ),
        ),
      ],
    );
  }
}
