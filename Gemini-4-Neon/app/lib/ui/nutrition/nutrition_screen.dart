import 'package:flutter/material.dart';

import '../../core/models/meal_entry.dart';
import '../../core/models/nutrients.dart';
import '../../core/services/nutrition_service.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/date_strip.dart';
import '../widgets/entry_dialogs.dart';
import '../widgets/nutrient_breakdown_card.dart';
import '../widgets/trend_chart.dart';
import 'food_detail_log_screen.dart';
import 'food_search_screen.dart';
import 'nutrition_goals_screen.dart';

/// Complete Nutrition Diary view: meals, macros, water quick-add, caffeine,
/// all 31 nutrients, voluntary goals, and selectable 7d/28d nutrient trend (P03, P06).
class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  int _trendDays = 7;
  bool _trendWater = false;
  NutrientKey _trendNutrient = NutrientKey.caloriesKcal;
  bool _showHydrationEntries = false;

  Future<void> _openAddFood({MealType? mealType}) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => FoodSearchScreen(
          controller: widget.controller,
          targetDate: widget.controller.selectedDate,
          initialMealType: mealType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = widget.controller;
    final date = c.selectedDate;
    final summary = c.nutritionService.summarizeDay(date);
    final trend = c.nutritionService.buildTrend(
      endDate: date,
      days: _trendDays,
      nutrient: _trendNutrient,
      isWater: _trendWater,
    );

    final double? trendGoal = _trendWater
        ? c.nutritionGoals.waterMl?.toDouble()
        : switch (_trendNutrient) {
            NutrientKey.caloriesKcal => c.nutritionGoals.caloriesKcal,
            NutrientKey.proteinG => c.nutritionGoals.proteinG,
            NutrientKey.carbsG => c.nutritionGoals.carbsG,
            NutrientKey.fatG => c.nutritionGoals.fatG,
            _ => null,
          };

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          DateStrip(
            selectedDate: date,
            today: c.today,
            onDateChanged: c.selectDate,
          ),
          const SizedBox(height: 12),
          _DailyMacrosCard(
            summary: summary,
            onEditGoals: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NutritionGoalsScreen(controller: c),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _WaterAndCaffeineCard(
            controller: c,
            summary: summary,
            showEntries: _showHydrationEntries,
            onToggleEntries: () => setState(
              () => _showHydrationEntries = !_showHydrationEntries,
            ),
          ),
          const SizedBox(height: 12),
          for (final mealType in MealType.values) ...[
            _MealSectionCard(
              controller: c,
              mealType: mealType,
              entries: summary.mealsForType(mealType),
              totals: summary.totalsForMealType(mealType),
              onAdd: () => _openAddFood(mealType: mealType),
              onEditEntry: (entry) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FoodDetailLogScreen(
                    controller: c,
                    food: entry.toSnapshotFoodItem(),
                    existingEntry: entry,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 2),
          NutrientBreakdownCard(
            profile: summary.totals,
            recordedKeys: summary.recordedNutrients,
          ),
          const SizedBox(height: 12),
          _NutritionTrendCard(
            trend: trend,
            days: _trendDays,
            isWater: _trendWater,
            nutrient: _trendNutrient,
            goalLine: trendGoal,
            onDaysChanged: (d) => setState(() => _trendDays = d),
            onMetricChanged: ({required bool isWater, NutrientKey? key}) {
              setState(() {
                _trendWater = isWater;
                if (key != null) _trendNutrient = key;
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddFood(),
        icon: const Icon(Icons.add),
        label: Text(l10n.addFood),
      ),
    );
  }
}

class _DailyMacrosCard extends StatelessWidget {
  const _DailyMacrosCard({
    required this.summary,
    required this.onEditGoals,
  });

  final DailyNutritionSummary summary;
  final VoidCallback onEditGoals;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totals = summary.totals;
    final goals = summary.goals;
    final accent = MorphColors.nutrition(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.formatNumber(totals.caloriesKcal, decimals: 0)} kcal',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      if (goals.caloriesKcal != null)
                        Text(
                          '${l10n.t('Ziel', 'Goal')}: ${l10n.formatNumber(goals.caloriesKcal!, decimals: 0)} kcal',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onEditGoals,
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(l10n.t('Ziele', 'Goals')),
                ),
              ],
            ),
            if (goals.caloriesKcal != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (totals.caloriesKcal / goals.caloriesKcal!)
                      .clamp(0.0, 1.0),
                  minHeight: 7,
                  color: accent,
                  backgroundColor: accent.withValues(alpha: 0.14),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _MacroBarTile(
                    label: l10n.nutrientName(NutrientKey.proteinG),
                    value: totals.proteinG,
                    goal: goals.proteinG,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MacroBarTile(
                    label: l10n.nutrientName(NutrientKey.carbsG),
                    value: totals.carbsG,
                    goal: goals.carbsG,
                    color: MorphColors.water(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MacroBarTile(
                    label: l10n.nutrientName(NutrientKey.fatG),
                    value: totals.fatG,
                    goal: goals.fatG,
                    color: MorphColors.caffeine(context),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroBarTile extends StatelessWidget {
  const _MacroBarTile({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  final String label;
  final double value;
  final double? goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '${l10n.formatNumber(value)} g',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          if (goal != null) ...[
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: (value / goal!).clamp(0.0, 1.0),
                minHeight: 4,
                color: color,
                backgroundColor: color.withValues(alpha: 0.16),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '/ ${l10n.formatNumber(goal!, decimals: 0)} g',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WaterAndCaffeineCard extends StatelessWidget {
  const _WaterAndCaffeineCard({
    required this.controller,
    required this.summary,
    required this.showEntries,
    required this.onToggleEntries,
  });

  final AppController controller;
  final DailyNutritionSummary summary;
  final bool showEntries;
  final VoidCallback onToggleEntries;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final waterColor = MorphColors.water(context);
    final caffColor = MorphColors.caffeine(context);
    final waterGoal = summary.goals.waterMl;
    final hasAny =
        summary.waters.isNotEmpty || summary.caffeines.isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_outlined, color: waterColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.water}: ${summary.waterMl} ml'
                    '${waterGoal != null ? ' / $waterGoal ml' : ''}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
                if (hasAny)
                  TextButton(
                    onPressed: onToggleEntries,
                    child: Text(showEntries ? l10n.showLess : l10n.details),
                  ),
              ],
            ),
            if (waterGoal != null) ...[
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (summary.waterMl / waterGoal).clamp(0.0, 1.0),
                  minHeight: 6,
                  color: waterColor,
                  backgroundColor: waterColor.withValues(alpha: 0.14),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ml in controller.preferences.waterQuickAmountsMl)
                  ActionChip(
                    avatar: Icon(Icons.add, size: 16, color: waterColor),
                    label: Text('$ml ml'),
                    onPressed: () => controller.addWater(ml),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.tune, size: 16),
                  label: Text(l10n.customAmount),
                  onPressed: () =>
                      EntryDialogs.showWaterSheet(context, controller),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(),
            ),
            Row(
              children: [
                Icon(Icons.coffee_outlined, color: caffColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${l10n.caffeine}: ${l10n.formatNumber(summary.totalCaffeineMg, decimals: 0)} mg',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      if (summary.caffeineFromFoodMg > 0 &&
                          summary.caffeineAddedMg > 0)
                        Text(
                          l10n.foodAndAddedCaffeine,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      EntryDialogs.showCaffeineSheet(context, controller),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.caffeine),
                ),
              ],
            ),
            if (showEntries && hasAny) ...[
              const SizedBox(height: 10),
              const Divider(),
              for (final w in summary.waters)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.water_drop_outlined, color: waterColor),
                  title: Text('${w.amountMl} ml ${l10n.water}'),
                  subtitle: w.note != null ? Text(w.note!) : null,
                  onTap: () => EntryDialogs.showWaterSheet(
                    context,
                    controller,
                    existing: w,
                  ),
                ),
              for (final cf in summary.caffeines)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.coffee_outlined, color: caffColor),
                  title: Text(
                    '${cf.label ?? l10n.caffeine} · ${l10n.formatNumber(cf.amountMg, decimals: 0)} mg',
                  ),
                  subtitle: cf.note != null ? Text(cf.note!) : null,
                  onTap: () => EntryDialogs.showCaffeineSheet(
                    context,
                    controller,
                    existing: cf,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MealSectionCard extends StatelessWidget {
  const _MealSectionCard({
    required this.controller,
    required this.mealType,
    required this.entries,
    required this.totals,
    required this.onAdd,
    required this.onEditEntry,
  });

  final AppController controller;
  final MealType mealType;
  final List<MealEntry> entries;
  final NutrientProfile totals;
  final VoidCallback onAdd;
  final ValueChanged<MealEntry> onEditEntry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.mealTypeName(mealType),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      if (entries.isNotEmpty)
                        Text(
                          '${totals.caloriesKcal.round()} kcal · '
                          'P ${l10n.formatNumber(totals.proteinG)}g · '
                          '${l10n.isEn ? 'C' : 'KH'} ${l10n.formatNumber(totals.carbsG)}g · '
                          'F ${l10n.formatNumber(totals.fatG)}g',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: '${l10n.addFood} (${l10n.mealTypeName(mealType)})',
                  onPressed: onAdd,
                ),
              ],
            ),
          ),
          if (entries.isNotEmpty) ...[
            const Divider(),
            for (var i = 0; i < entries.length; i++) ...[
              _MealRow(
                entry: entries[i],
                onTap: () => onEditEntry(entries[i]),
                onRelog: () async {
                  await controller.relogMeal(entries[i]);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.relogged)),
                    );
                  }
                },
              ),
              if (i + 1 < entries.length) const Divider(indent: 16, endIndent: 16),
            ],
          ],
        ],
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow({
    required this.entry,
    required this.onTap,
    required this.onRelog,
  });

  final MealEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRelog;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final n = entry.computedNutrients;

    return ListTile(
      onTap: onTap,
      title: Text(
        entry.foodName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${l10n.formatNumber(entry.amount)} ${l10n.amountUnitShort(entry.unit)} · '
        '${n.caloriesKcal.round()} kcal · '
        'P ${l10n.formatNumber(n.proteinG)}g · '
        '${l10n.isEn ? 'C' : 'KH'} ${l10n.formatNumber(n.carbsG)}g · '
        'F ${l10n.formatNumber(n.fatG)}g',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: IconButton(
        icon: const Icon(Icons.replay_rounded, size: 20),
        tooltip: l10n.logAgain,
        onPressed: onRelog,
      ),
    );
  }
}

class _NutritionTrendCard extends StatelessWidget {
  const _NutritionTrendCard({
    required this.trend,
    required this.days,
    required this.isWater,
    required this.nutrient,
    required this.goalLine,
    required this.onDaysChanged,
    required this.onMetricChanged,
  });

  final NutritionTrendSeries trend;
  final int days;
  final bool isWater;
  final NutrientKey nutrient;
  final double? goalLine;
  final ValueChanged<int> onDaysChanged;
  final void Function({required bool isWater, NutrientKey? key}) onMetricChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color =
        isWater ? MorphColors.water(context) : MorphColors.nutrition(context);
    final decimals = isWater ? 0 : nutrient.displayDecimals;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.nutritionTrends,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                SegmentedButton<int>(
                  segments: [
                    ButtonSegment(value: 7, label: Text(l10n.days7)),
                    ButtonSegment(value: 28, label: Text(l10n.days28)),
                  ],
                  selected: {days},
                  onSelectionChanged: (s) => onDaysChanged(s.first),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue:
                  isWater ? NutritionService.waterMetricId : nutrient.jsonKey,
              decoration: InputDecoration(
                labelText: l10n.selectNutrient,
                isDense: true,
              ),
              items: [
                DropdownMenuItem(
                  value: NutritionService.waterMetricId,
                  child: Text('${l10n.water} (ml)'),
                ),
                for (final k in NutrientKey.values)
                  DropdownMenuItem(
                    value: k.jsonKey,
                    child: Text('${l10n.nutrientName(k)} (${k.unit})'),
                  ),
              ],
              onChanged: (val) {
                if (val == null) return;
                if (val == NutritionService.waterMetricId) {
                  onMetricChanged(isWater: true);
                } else {
                  final k = NutrientKey.fromJsonKey(val);
                  if (k != null) onMetricChanged(isWater: false, key: k);
                }
              },
            ),
            const SizedBox(height: 14),
            TrendChart(
              points: trend.points
                  .map(
                    (p) => ChartPoint(
                      date: p.date,
                      value: p.value,
                      hasData: p.hasData,
                    ),
                  )
                  .toList(),
              color: color,
              unit: trend.unit,
              style: TrendChartStyle.bar,
              goalLine: goalLine,
              decimals: decimals,
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${l10n.average}: ${l10n.formatNumber(trend.average, decimals: decimals)} ${trend.unit}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${l10n.maximum}: ${l10n.formatNumber(trend.maxValue, decimals: decimals)} ${trend.unit}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
