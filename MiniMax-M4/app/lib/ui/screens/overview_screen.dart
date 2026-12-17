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
import 'day_detail_screen.dart';
import 'food_search_screen.dart';
import 'hydration_editors.dart';
import 'symptom_editor_screen.dart';
import 'trends_screen.dart';
import 'weight_editor_screen.dart';

/// Übersicht über den ausgewählten Tag.
///
/// Die Karte eines Bereichs erscheint nur, wenn der Bereich in den
/// Einstellungen für die Übersicht freigegeben ist. Jede Karte zeigt die
/// wichtigsten Werte des Tages und bietet die passende Erfassung an.
class OverviewScreen extends StatelessWidget {
  const OverviewScreen({
    super.key,
    required this.controller,
    required this.onOpenArea,
    required this.onOpenSettings,
  });

  final AppController controller;
  final ValueChanged<Area> onOpenArea;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final settings = controller.settings;
    final visible =
        Area.values.where(settings.isAreaVisible).toList(growable: false);
    final date = controller.selectedDate;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        DateNavigator(
          date: date,
          today: controller.today,
          onChanged: controller.selectDate,
        ),
        const SizedBox(height: 8),
        if (visible.isEmpty)
          _noAreas(context)
        else
          for (final area in visible) ...<Widget>[
            _card(context, area),
            const SizedBox(height: 12),
          ],
        _footer(context, date),
      ],
    );
  }

  Widget _card(BuildContext context, Area area) {
    return switch (area) {
      Area.nutrition => _nutritionCard(context),
      Area.cycle => _cycleCard(context),
      Area.weight => _weightCard(context),
      Area.symptoms => _symptomsCard(context),
    };
  }

  Widget _openButton(BuildContext context, Area area) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: const Icon(Icons.chevron_right),
      tooltip: '${l10n.overviewOpenArea}: ${Labels.area(l10n, area)}',
      onPressed: () => onOpenArea(area),
    );
  }

  Widget _noAreas(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        EmptyHint(
          text: l10n.overviewNoAreas,
          icon: Icons.dashboard_customize_outlined,
        ),
        Text(
          l10n.overviewNoAreasHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.settings_outlined),
          label: Text(l10n.navSettings),
          onPressed: onOpenSettings,
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  // ------------------------------------------------------------ Ernährung

  Widget _nutritionCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final day = controller.app.nutrition.day(date);
    final accent = MorphHealthTheme.areaColor(Area.nutrition, theme.brightness);
    final waterGoal = day.goals.waterMl;
    return SectionCard(
      title: Labels.area(l10n, Area.nutrition),
      subtitle: l10n.overviewEntriesCount(day.entries.length),
      icon: Icons.restaurant_outlined,
      accent: accent,
      trailing: _openButton(context, Area.nutrition),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          NutrientSummaryGrid(
            values: day.totals,
            goals: day.goals,
            color: accent,
          ),
          const SizedBox(height: 8),
          if (waterGoal != null && waterGoal > 0)
            GoalBar(
              label: l10n.overviewWater,
              valueText: '${Fmt.number(context, day.waterMl, decimals: 0)} ml',
              goalText: '${Fmt.number(context, waterGoal, decimals: 0)} ml',
              progress: day.waterMl / waterGoal,
              color: accent,
            )
          else
            KeyValueRow(
              label: l10n.overviewWater,
              value: '${Fmt.number(context, day.waterMl, decimals: 0)} ml',
            ),
          KeyValueRow(
            label: l10n.overviewCaffeine,
            value: '${Fmt.number(context, day.caffeineTotalMg, decimals: 0)} mg',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.tonalIcon(
                icon: const Icon(Icons.add),
                label: Text(l10n.overviewAddEntry),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => FoodSearchScreen(
                      controller: controller,
                      date: date,
                      meal: MealType.snack,
                    ),
                  ),
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.water_drop_outlined),
                label: Text(l10n.overviewQuickWater),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => WaterEditorScreen(
                      controller: controller,
                      date: date,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l10n.nutritionWaterQuick, style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final amount in NutritionService.waterQuickAmounts)
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: Text('${decimalInput(amount)} ml'),
                  onPressed: () => _quickWater(context, date, amount),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _quickWater(
    BuildContext context,
    LocalDate date,
    double amount,
  ) async {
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

  // ---------------------------------------------------------------- Zyklus

  Widget _cycleCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final cycle = controller.app.cycle;
    final accent = MorphHealthTheme.areaColor(Area.cycle, theme.brightness);
    final periods = cycle.periods();
    final period = cycle.periodOn(date);
    final bleeding = cycle.bleedingOn(date);
    final forecast = cycle.forecast(on: date);
    final expected = forecast.expectedStart;
    final days = forecast.daysUntilExpected;
    String? expectedText;
    if (forecast.enabled && expected != null && days != null) {
      final relative = days == 0
          ? l10n.overviewExpectedToday
          : (days > 0
              ? l10n.overviewExpectedIn(l10n.cycleDaysUntil(days))
              : l10n.overviewOverdue);
      expectedText = '${Fmt.date(context, expected)} · $relative';
    }
    return SectionCard(
      title: Labels.area(l10n, Area.cycle),
      subtitle: period != null && period.endDate == null
          ? l10n.overviewPeriodOngoing
          : null,
      icon: Icons.favorite_outline,
      accent: accent,
      trailing: _openButton(context, Area.cycle),
      child: periods.isEmpty
          ? EmptyHint(text: l10n.overviewCycleNone, icon: Icons.event_outlined)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (period != null)
                  KeyValueRow(
                    label: l10n.historyKindPeriod,
                    value: l10n.overviewPeriodDay(
                      (date.differenceInDays(period.startDate) + 1).toString(),
                    ),
                  )
                else
                  KeyValueRow(
                    label: l10n.historyKindPeriod,
                    value: l10n.cycleNoPeriodOnDay,
                  ),
                if (bleeding != null)
                  KeyValueRow(
                    label: l10n.cycleBleeding,
                    value: Labels.flow(l10n, bleeding.intensity),
                  ),
                if (forecast.enabled && forecast.cycleDay != null)
                  KeyValueRow(
                    label: l10n.cycleDayLabel,
                    value: l10n.cycleDay(forecast.cycleDay.toString()),
                  ),
                if (expectedText != null)
                  KeyValueRow(
                    label: l10n.cycleExpectedStart,
                    value: expectedText,
                  ),
              ],
            ),
    );
  }

  // --------------------------------------------------------------- Gewicht

  Widget _weightCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final service = controller.app.weight;
    final unit = controller.settings.weightUnit;
    final accent = MorphHealthTheme.areaColor(Area.weight, theme.brightness);
    final entry = service.onDate(date);
    final latest = service.latest();
    return SectionCard(
      title: Labels.area(l10n, Area.weight),
      icon: Icons.monitor_weight_outlined,
      accent: accent,
      trailing: _openButton(context, Area.weight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (entry != null)
            WeightTile(
              entry: entry,
              unit: unit,
              showDate: false,
              onTap: () => _openWeightEditor(context, date, entry),
            )
          else if (latest != null) ...<Widget>[
            Text(l10n.overviewWeightNone, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            KeyValueRow(
              label: l10n.overviewWeightLatest,
              value: '${Fmt.shortDate(context, latest.date)} · ${Fmt.number(context, latest.valueIn(unit), decimals: 1)} ${Labels.weightUnit(l10n, unit)}',
            ),
          ] else
            EmptyHint(
              text: l10n.overviewWeightNoneAtAll,
              icon: Icons.monitor_weight_outlined,
            ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.add),
            label: Text(entry == null ? l10n.overviewAddWeight : l10n.weightEdit),
            onPressed: () => _openWeightEditor(context, date, entry),
          ),
        ],
      ),
    );
  }

  void _openWeightEditor(
    BuildContext context,
    LocalDate date,
    WeightEntry? entry,
  ) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WeightEditorScreen(
          controller: controller,
          date: date,
          entry: entry,
        ),
      ),
    );
  }

  // ------------------------------------------------------------- Symptome

  Widget _symptomsCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final entries = controller.app.symptoms.onDate(date);
    final accent = MorphHealthTheme.areaColor(Area.symptoms, theme.brightness);
    return SectionCard(
      title: Labels.area(l10n, Area.symptoms),
      subtitle: l10n.overviewEntriesCount(entries.length),
      icon: Icons.healing_outlined,
      accent: accent,
      trailing: _openButton(context, Area.symptoms),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (entries.isEmpty)
            Text(l10n.overviewSymptomsNone, style: theme.textTheme.bodyMedium)
          else
            for (final entry in entries)
              SymptomTile(
                entry: entry,
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => SymptomEditorScreen(
                      controller: controller,
                      date: date,
                      entry: entry,
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.add),
            label: Text(l10n.overviewAddSymptom),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => SymptomEditorScreen(
                  controller: controller,
                  date: date,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- Fußteil

  Widget _footer(BuildContext context, LocalDate date) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        OutlinedButton.icon(
          icon: const Icon(Icons.today_outlined),
          label: Text(l10n.overviewDayDetail),
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => DayDetailScreen(controller: controller, date: date),
            ),
          ),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.show_chart),
          label: Text(l10n.overviewTrends),
          onPressed: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => TrendsScreen(controller: controller),
            ),
          ),
        ),
      ],
    );
  }
}
