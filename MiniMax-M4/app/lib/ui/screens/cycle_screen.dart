import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/cycle_calendar.dart';
import '../widgets/entry_tiles.dart';
import '../widgets/forecast_card.dart';
import 'day_detail_screen.dart';
import 'period_editor_screen.dart';
import 'symptom_editor_screen.dart';

/// Periodentracker: Kalender, Tagesaktionen, Einschätzung und Verlauf.
class CycleScreen extends StatelessWidget {
  const CycleScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Future<void> _startPeriod(BuildContext context, LocalDate date) async {
    final l10n = AppLocalizations.of(context);
    await guardSave(
      context,
      () => controller.app.cycle.savePeriod(startDate: date),
      successMessage: l10n.cyclePeriodSaved,
    );
  }

  Future<void> _endPeriod(BuildContext context, Period period, LocalDate date) async {
    final l10n = AppLocalizations.of(context);
    await guardSave(
      context,
      () => controller.app.cycle.savePeriod(
        id: period.id,
        startDate: period.startDate,
        endDate: date,
      ),
      successMessage: l10n.cyclePeriodSaved,
    );
  }

  void _editPeriod(BuildContext context, Period period) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PeriodEditorScreen(controller: controller, period: period),
      ),
    );
  }

  void _newPeriod(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => PeriodEditorScreen(
          controller: controller,
          initialStart: controller.selectedDate,
        ),
      ),
    );
  }

  Widget _dayCard(
    BuildContext context,
    LocalDate date,
    Period? period,
    BleedingDay? bleeding,
    List<SymptomEntry> symptoms,
    Color accent,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String periodText;
    if (period == null) {
      periodText = l10n.cycleNoPeriodOnDay;
    } else {
      final dayIndex = date.differenceInDays(period.startDate) + 1;
      periodText = '${l10n.overviewPeriodDay(dayIndex.toString())} · ${period.isOpen
              ? l10n.cyclePeriodOngoing
              : l10n.cyclePeriodLength(period.lengthInDays ?? 0)}';
    }
    return SectionCard(
      title: Fmt.dateWithWeekday(context, date),
      subtitle: l10n.cycleSelectedDay,
      icon: Icons.event_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(periodText, style: theme.textTheme.bodyMedium),
          if (period?.notes != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                period!.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          if (bleeding != null) ...<Widget>[
            const SizedBox(height: 8),
            KeyValueRow(
              label: l10n.cycleBleeding,
              value: Labels.flow(l10n, bleeding.intensity),
            ),
            if (bleeding.notes != null)
              Text(
                bleeding.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              if (period == null)
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.play_arrow),
                  label: Text(l10n.cycleStartHere),
                  onPressed: () => _startPeriod(context, date),
                ),
              if (period != null && period.isOpen && date != period.startDate)
                FilledButton.tonalIcon(
                  icon: const Icon(Icons.stop),
                  label: Text(l10n.cycleEndHere),
                  onPressed: () => _endPeriod(context, period, date),
                ),
              if (period != null)
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.cyclePeriodEdit),
                  onPressed: () => _editPeriod(context, period),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.water_drop_outlined),
                label: Text(
                  bleeding == null
                      ? l10n.cycleBleedingAdd
                      : l10n.cycleBleedingEdit,
                ),
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => BleedingEditorScreen(
                        controller: controller,
                        date: date,
                      ),
                    ),
                  );
                },
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.healing_outlined),
                label: Text(l10n.symptomAdd),
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => SymptomEditorScreen(
                        controller: controller,
                        date: date,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.cycleSymptomsOnDay,
            style: theme.textTheme.labelLarge,
          ),
          if (symptoms.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                l10n.overviewSymptomsNone,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          else
            ...symptoms.map(
              (entry) => SymptomTile(
                entry: entry,
                onTap: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => SymptomEditorScreen(
                        controller: controller,
                        date: date,
                        entry: entry,
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.view_day_outlined),
              label: Text(l10n.cycleOpenDay),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => DayDetailScreen(
                      controller: controller,
                      date: date,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _historyCard(BuildContext context, Color accent) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final cycle = controller.app.cycle;
    final periods = cycle.periods().reversed.toList(growable: false);
    final bleeding = cycle.bleedingDays();
    return SectionCard(
      title: l10n.cycleHistory,
      icon: Icons.history,
      accent: accent,
      trailing: TextButton.icon(
        icon: const Icon(Icons.add),
        label: Text(l10n.cyclePeriodNew),
        onPressed: () => _newPeriod(context),
      ),
      child: periods.isEmpty
          ? EmptyHint(text: l10n.cycleHistoryEmpty)
          : Column(
              children: periods.map((period) {
                final flows = <FlowIntensity>[];
                for (final day in bleeding) {
                  if (period.covers(day.date) && !flows.contains(day.intensity)) {
                    flows.add(day.intensity);
                  }
                }
                flows.sort((a, b) => b.level.compareTo(a.level));
                final end = period.endDate;
                return ListTile(
                  title: Text(
                    Fmt.date(context, period.startDate) +
                        (end == null
                            ? ' – ${l10n.cyclePeriodOngoing}'
                            : ' – ${Fmt.date(context, end)}'),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        <String>[
                          if (end != null)
                            l10n.cyclePeriodLength(period.lengthInDays ?? 0),
                          if (flows.isNotEmpty)
                            flows.map((flow) => Labels.flow(l10n, flow)).join(', '),
                          if (period.notes != null) period.notes!,
                        ].join(' · '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editPeriod(context, period),
                );
              }).toList(growable: false),
            ),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final date = controller.selectedDate;
    final cycle = controller.app.cycle;
    final accent = MorphHealthTheme.areaColor(Area.cycle, theme.brightness);
    final days = cycle.month(date.firstOfMonth);
    final period = cycle.periodOn(date);
    final bleeding = cycle.bleedingOn(date);
    final symptoms = controller.app.symptoms.onDate(date);
    final forecast = cycle.forecast(on: date);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: <Widget>[
        MonthNavigator(
          month: date.firstOfMonth,
          onChanged: (month) {
            final day = date.day;
            final clamped = day > month.daysInMonth ? month.daysInMonth : day;
            controller.selectDate(LocalDate(month.year, month.month, clamped));
          },
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CycleCalendar(
              month: date.firstOfMonth,
              days: days,
              selected: date,
              onSelected: controller.selectDate,
              accent: accent,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _dayCard(context, date, period, bleeding, symptoms, accent),
        const SizedBox(height: 12),
        if (forecast.enabled)
          ForecastCard(forecast: forecast, accent: accent)
        else
          SectionCard(
            title: l10n.cycleForecast,
            icon: Icons.insights_outlined,
            accent: accent,
            child: Text(
              l10n.cycleForecastDisabled,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        const SizedBox(height: 12),
        _historyCard(context, accent),
      ],
    );
  }
}
