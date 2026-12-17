import 'package:flutter/material.dart';

import '../../core/models/period_record.dart';
import '../../core/models/user_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../nutrition/food_search_screen.dart';
import '../widgets/date_strip.dart';
import '../widgets/entry_dialogs.dart';
import 'day_detail_screen.dart';

/// Calm, customizable Overview displaying only the user's selected areas,
/// fast recurring actions, and direct entry to the unified Day Detail (P02, P06).
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.controller,
    required this.onNavigateModule,
  });

  final AppController controller;
  final ValueChanged<HealthModule> onNavigateModule;

  Future<void> _showModulesPicker(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListenableBuilder(
        listenable: controller,
        builder: (ctx, _) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.visibleAreas,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                for (final mod in HealthModule.values)
                  SwitchListTile(
                    title: Text(l10n.moduleName(mod)),
                    value: controller.preferences.isModuleVisible(mod),
                    onChanged: (v) => controller.toggleModule(mod, v),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = controller;
    final date = c.selectedDate;
    final prefs = c.preferences;
    final visible = prefs.visibleModules;

    final nutrition = visible.contains(HealthModule.nutrition)
        ? c.nutritionService.summarizeDay(date)
        : null;
    final cycleForecast = visible.contains(HealthModule.cycle)
        ? c.cycleService.forecast(on: date)
        : null;
    final periodLog = visible.contains(HealthModule.cycle)
        ? c.repository.periodDayLogForDate(date)
        : null;
    final latestWeight = visible.contains(HealthModule.weight)
        ? c.repository.latestWeight
        : null;
    final dayWeights = visible.contains(HealthModule.weight)
        ? c.repository.weightsForDate(date)
        : const [];
    final daySymptoms = visible.contains(HealthModule.symptoms)
        ? c.repository.symptomsForDate(date)
        : const [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        DateStrip(
          selectedDate: date,
          today: c.today,
          onDateChanged: c.selectDate,
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DayDetailScreen(
                      controller: c,
                      initialDate: date,
                    ),
                  ),
                ),
                icon: const Icon(Icons.view_day_outlined, size: 18),
                label: Text(l10n.openDayDetail),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => _showModulesPicker(context),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(l10n.t('Bereiche', 'Areas')),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (visible.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text(
                    l10n.noVisibleAreasHint,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _showModulesPicker(context),
                    child: Text(l10n.chooseAreas),
                  ),
                ],
              ),
            ),
          ),

        if (nutrition != null) ...[
          _OverviewCard(
            icon: Icons.restaurant_outlined,
            color: MorphColors.nutrition(context),
            title: l10n.navNutrition,
            onOpen: () => onNavigateModule(HealthModule.nutrition),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${nutrition.totals.caloriesKcal.round()} kcal'
                  '${nutrition.goals.caloriesKcal != null ? ' / ${nutrition.goals.caloriesKcal!.round()} kcal' : ''}',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Protein ${l10n.formatNumber(nutrition.totals.proteinG)}g · '
                  '${l10n.isEn ? 'Carbs' : 'KH'} ${l10n.formatNumber(nutrition.totals.carbsG)}g · '
                  '${l10n.isEn ? 'Fat' : 'Fett'} ${l10n.formatNumber(nutrition.totals.fatG)}g',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '${l10n.water}: ${nutrition.waterMl} ml'
                  '${nutrition.goals.waterMl != null ? ' / ${nutrition.goals.waterMl} ml' : ''}'
                  ' · ${l10n.caffeine}: ${l10n.formatNumber(nutrition.totalCaffeineMg, decimals: 0)} mg',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FoodSearchScreen(
                            controller: c,
                            targetDate: date,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.t('Essen', 'Food')),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => c.addWater(250, date: date),
                      icon: const Icon(Icons.water_drop_outlined, size: 18),
                      label: const Text('+250 ml'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => EntryDialogs.showCaffeineSheet(
                        context,
                        c,
                        date: date,
                      ),
                      icon: const Icon(Icons.coffee_outlined, size: 18),
                      label: Text(l10n.caffeine),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (cycleForecast != null) ...[
          _OverviewCard(
            icon: Icons.water_drop_rounded,
            color: MorphColors.cycle(context),
            title: l10n.periodTracker,
            onOpen: () => onNavigateModule(HealthModule.cycle),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!prefs.cycleJournalOnly) ...[
                  Text(
                    l10n.forecastHeadline(cycleForecast),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (cycleForecast.predictedWindowStart != null &&
                      cycleForecast.predictedWindowEnd != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.planningWindow}: ${l10n.formatDate(cycleForecast.predictedWindowStart!)} – ${l10n.formatDate(cycleForecast.predictedWindowEnd!)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ] else ...[
                  Text(
                    l10n.journalOnlyMode,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
                if (periodLog != null && periodLog.flow != FlowIntensity.none) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${l10n.formatDate(date)}: ${l10n.flowName(periodLog.flow)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () => EntryDialogs.showPeriodDayLogSheet(
                        context,
                        c,
                        date: date,
                      ),
                      icon: const Icon(Icons.edit_note_rounded, size: 18),
                      label: Text(l10n.bleedingStrength),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => EntryDialogs.showPeriodSpanSheet(
                        context,
                        c,
                        initialStart: date,
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l10n.logPeriod),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (visible.contains(HealthModule.weight)) ...[
          _OverviewCard(
            icon: Icons.monitor_weight_outlined,
            color: MorphColors.weight(context),
            title: l10n.weight,
            onOpen: () => onNavigateModule(HealthModule.weight),
            body: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dayWeights.isNotEmpty
                            ? '${l10n.formatNumber(dayWeights.last.valueIn(prefs.weightUnit))} ${prefs.weightUnit.jsonValue}'
                            : latestWeight != null
                                ? '${l10n.formatNumber(latestWeight.valueIn(prefs.weightUnit))} ${prefs.weightUnit.jsonValue}'
                                : '—',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                      if (dayWeights.isEmpty && latestWeight != null)
                        Text(
                          '${l10n.t('Zuletzt am', 'Last on')} ${l10n.formatDate(latestWeight.date)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: () => EntryDialogs.showWeightSheet(
                    context,
                    c,
                    date: date,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.add),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        if (visible.contains(HealthModule.symptoms))
          _OverviewCard(
            icon: Icons.healing_outlined,
            color: MorphColors.symptom(context),
            title: l10n.symptoms,
            onOpen: () => onNavigateModule(HealthModule.symptoms),
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (daySymptoms.isEmpty)
                  Text(
                    l10n.noDataForDay,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final s in daySymptoms)
                        ActionChip(
                          label: Text('${s.name} · ${s.intensity}/10'),
                          onPressed: () => EntryDialogs.showSymptomSheet(
                            context,
                            c,
                            existing: s,
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () => EntryDialogs.showSymptomSheet(
                    context,
                    c,
                    date: date,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.addSymptom),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.onOpen,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onOpen;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 20),
                ],
              ),
              const SizedBox(height: 10),
              body,
            ],
          ),
        ),
      ),
    );
  }
}
