import 'package:flutter/material.dart';

import '../../core/models/id_generator.dart';
import '../../core/models/local_date.dart';
import '../../core/models/period_record.dart';
import '../../core/services/cycle_service.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/entry_dialogs.dart';
import '../widgets/trend_chart.dart';

/// Intelligent Personal Period Tracker with navigable month calendar,
/// transparent forecast explanation, journal-only mode, flow/spotting/notes,
/// cycle history, and day-level symptoms right in context (P04, P06).
class CycleScreen extends StatefulWidget {
  const CycleScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<CycleScreen> createState() => _CycleScreenState();
}

class _CycleScreenState extends State<CycleScreen> {
  late int _viewYear;
  late int _viewMonth;
  bool _showExplanation = false;

  @override
  void initState() {
    super.initState();
    final d = widget.controller.selectedDate;
    _viewYear = d.year;
    _viewMonth = d.month;
  }

  void _shiftMonth(int delta) {
    final anchor = LocalDate(_viewYear, _viewMonth, 1).addMonths(delta);
    setState(() {
      _viewYear = anchor.year;
      _viewMonth = anchor.month;
    });
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_viewYear, _viewMonth, 1),
      firstDate: DateTime(1990),
      lastDate: DateTime(widget.controller.today.year + 2, 12, 31),
    );
    if (picked != null) {
      final d = LocalDate.fromDateTime(picked);
      setState(() {
        _viewYear = d.year;
        _viewMonth = d.month;
      });
      widget.controller.selectDate(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = widget.controller;
    final today = c.today;
    final selected = c.selectedDate;
    final journalOnly = c.preferences.cycleJournalOnly;
    final forecast = c.cycleService.forecast(on: today);
    final history = c.cycleService.buildHistory();
    final accent = MorphColors.cycle(context);

    // Ongoing period check for 1-tap start/end convenience.
    final ongoingPeriod = c.repository.allPeriods
        .cast<PeriodRecord?>()
        .lastWhere((p) => p != null && p.endDate == null, orElse: () => null);

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (!journalOnly) ...[
            _ForecastCard(
              forecast: forecast,
              expanded: _showExplanation,
              onToggleExpand: () =>
                  setState(() => _showExplanation = !_showExplanation),
              ongoingPeriod: ongoingPeriod,
              today: today,
              onStartToday: () async {
                final err = c.cycleService.validatePeriodSpan(
                  startDate: today,
                  endDate: null,
                  languageCode: l10n.languageCode,
                );
                if (err != null) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(err)));
                  return;
                }
                await c.savePeriod(
                  PeriodRecord(
                    id: IdGenerator.nextId('period'),
                    startDate: today,
                  ),
                );
              },
              onEndToday: ongoingPeriod == null
                  ? null
                  : () async {
                      if (today.isBefore(ongoingPeriod.startDate)) return;
                      await c.savePeriod(
                        ongoingPeriod.copyWith(endDate: today),
                      );
                    },
            ),
            const SizedBox(height: 12),
          ] else ...[
            Card(
              child: ListTile(
                leading: Icon(Icons.book_outlined, color: accent),
                title: Text(l10n.journalOnlyMode),
                subtitle: Text(l10n.journalOnlySubtitle),
                trailing: Switch(
                  value: journalOnly,
                  onChanged: c.setCycleJournalOnly,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          _MonthCalendarCard(
            controller: c,
            year: _viewYear,
            month: _viewMonth,
            selectedDate: selected,
            today: today,
            forecast: journalOnly ? null : forecast,
            onPrevMonth: () => _shiftMonth(-1),
            onNextMonth: () => _shiftMonth(1),
            onPickMonth: _pickMonth,
            onJumpToday: () {
              setState(() {
                _viewYear = today.year;
                _viewMonth = today.month;
              });
              c.selectDate(today);
            },
            onSelectDay: c.selectDate,
          ),
          const SizedBox(height: 12),
          _SelectedDayContextCard(
            controller: c,
            date: selected,
            today: today,
          ),
          const SizedBox(height: 12),
          if (!journalOnly)
            Card(
              child: SwitchListTile(
                title: Text(l10n.journalOnlyMode),
                subtitle: Text(l10n.journalOnlySubtitle),
                value: journalOnly,
                onChanged: c.setCycleJournalOnly,
              ),
            ),
          if (!journalOnly) const SizedBox(height: 12),
          if (history.where((h) => h.cycleLengthDays != null).length >= 2) ...[
            _CycleLengthChartCard(history: history),
            const SizedBox(height: 12),
          ],
          _CycleHistoryCard(
            controller: c,
            history: history,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => EntryDialogs.showPeriodSpanSheet(
          context,
          c,
          initialStart: selected,
        ),
        icon: const Icon(Icons.add),
        label: Text(l10n.logPeriod),
      ),
    );
  }
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({
    required this.forecast,
    required this.expanded,
    required this.onToggleExpand,
    required this.ongoingPeriod,
    required this.today,
    required this.onStartToday,
    this.onEndToday,
  });

  final CycleForecast forecast;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final PeriodRecord? ongoingPeriod;
  final LocalDate today;
  final VoidCallback onStartToday;
  final VoidCallback? onEndToday;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = MorphColors.cycle(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_rounded, color: accent, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.personalEstimate,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    l10n.confidenceName(forecast.confidence),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.forecastHeadline(forecast),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            if (forecast.predictedWindowStart != null &&
                forecast.predictedWindowEnd != null) ...[
              const SizedBox(height: 6),
              Text(
                '${l10n.planningWindow}: ${l10n.formatDate(forecast.predictedWindowStart!)} – ${l10n.formatDate(forecast.predictedWindowEnd!)}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
            if (forecast.estimatedCycleLengthDays != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _StatChip(
                    label:
                        '${l10n.cycleLength}: ${l10n.formatNumber(forecast.estimatedCycleLengthDays!)} d',
                  ),
                  if (forecast.estimatedPeriodDurationDays != null)
                    _StatChip(
                      label:
                          '${l10n.periodDuration}: ${l10n.formatNumber(forecast.estimatedPeriodDurationDays!)} d',
                    ),
                  if (forecast.currentCycleDay != null)
                    _StatChip(
                      label: '${l10n.cycleDay} ${forecast.currentCycleDay}',
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (ongoingPeriod != null && onEndToday != null)
                  FilledButton.tonalIcon(
                    onPressed: onEndToday,
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(l10n.endPeriodToday),
                  )
                else
                  FilledButton.tonalIcon(
                    onPressed: onStartToday,
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(l10n.startPeriodToday),
                  ),
                const Spacer(),
                TextButton.icon(
                  onPressed: onToggleExpand,
                  icon: Icon(
                    expanded
                        ? Icons.expand_less_rounded
                        : Icons.info_outline_rounded,
                    size: 18,
                  ),
                  label: Text(l10n.t('Erklärung', 'Explain')),
                ),
              ],
            ),
            if (expanded) ...[
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(),
              ),
              Text(
                l10n.whyThisEstimate,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                forecast.explanationForLocale(l10n.languageCode),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Text(
                forecast.disclaimerForLocale(l10n.languageCode),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
      ),
    );
  }
}

class _MonthCalendarCard extends StatelessWidget {
  const _MonthCalendarCard({
    required this.controller,
    required this.year,
    required this.month,
    required this.selectedDate,
    required this.today,
    required this.forecast,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onPickMonth,
    required this.onJumpToday,
    required this.onSelectDay,
  });

  final AppController controller;
  final int year;
  final int month;
  final LocalDate selectedDate;
  final LocalDate today;
  final CycleForecast? forecast;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onPickMonth;
  final VoidCallback onJumpToday;
  final ValueChanged<LocalDate> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final firstDay = LocalDate(year, month, 1);
    final leadingBlanks = firstDay.weekday - 1; // Monday = 1 -> 0 blanks
    final daysInMonth = firstDay.daysInMonth;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final cycleColor = MorphColors.cycle(context);
    final spottingColor = MorphColors.spotting(context);
    final symptomColor = MorphColors.symptom(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: l10n.t('Vorheriger Monat', 'Previous month'),
                  onPressed: onPrevMonth,
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: onPickMonth,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.formatMonthYear(year, month),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: l10n.t('Nächster Monat', 'Next month'),
                  onPressed: onNextMonth,
                ),
                if (year != today.year || month != today.month)
                  TextButton(
                    onPressed: onJumpToday,
                    child: Text(l10n.today),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final wd in l10n.weekdayShortLabels)
                  Expanded(
                    child: Text(
                      wd,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 0.95,
              ),
              itemCount: totalCells,
              itemBuilder: (ctx, index) {
                final dayNum = index - leadingBlanks + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final d = LocalDate(year, month, dayNum);
                final isSelected = d == selectedDate;
                final isToday = d == today;
                final period = controller.cycleService
                    .periodCoveringDate(d, referenceToday: today);
                final dayLog = controller.repository.periodDayLogForDate(d);
                final hasSymptoms =
                    controller.repository.symptomsForDate(d).isNotEmpty;

                final isForecastWindow = forecast != null &&
                    forecast!.predictedWindowStart != null &&
                    forecast!.predictedWindowEnd != null &&
                    !d.isBefore(forecast!.predictedWindowStart!) &&
                    !d.isAfter(forecast!.predictedWindowEnd!) &&
                    period == null;

                final isPeriodDay =
                    period != null || (dayLog?.flow.isMenstrualFlow ?? false);
                final isSpotting =
                    dayLog?.flow == FlowIntensity.spotting;

                Color? bg;
                if (isPeriodDay) {
                  final alpha = switch (dayLog?.flow) {
                    FlowIntensity.heavy => 0.42,
                    FlowIntensity.medium => 0.30,
                    FlowIntensity.light => 0.20,
                    _ => 0.26,
                  };
                  bg = cycleColor.withValues(alpha: alpha);
                } else if (isSpotting) {
                  bg = spottingColor.withValues(alpha: 0.18);
                } else if (isForecastWindow) {
                  bg = cycleColor.withValues(alpha: 0.09);
                }

                return Semantics(
                  label: '${l10n.formatDate(d)}'
                      '${isPeriodDay ? ', ${l10n.t('Periode', 'Period')}' : ''}'
                      '${isSpotting ? ', Spotting' : ''}'
                      '${hasSymptoms ? ', ${l10n.symptoms}' : ''}',
                  selected: isSelected,
                  button: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onSelectDay(d),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : isToday
                                  ? cycleColor
                                  : isForecastWindow
                                      ? cycleColor.withValues(alpha: 0.38)
                                      : Colors.transparent,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNum',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isSpotting)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: spottingColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              if (hasSymptoms)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: symptomColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _LegendItem(
                  color: cycleColor.withValues(alpha: 0.32),
                  label: l10n.t('Periode', 'Period'),
                ),
                _LegendItem(
                  color: spottingColor,
                  isDot: true,
                  label: 'Spotting',
                ),
                if (forecast != null)
                  _LegendItem(
                    color: cycleColor.withValues(alpha: 0.12),
                    border: cycleColor.withValues(alpha: 0.5),
                    label: l10n.planningWindow,
                  ),
                _LegendItem(
                  color: symptomColor,
                  isDot: true,
                  label: l10n.symptoms,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.border,
    this.isDot = false,
  });

  final Color color;
  final Color? border;
  final String label;
  final bool isDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isDot ? 8 : 12,
          height: isDot ? 8 : 12,
          decoration: BoxDecoration(
            color: color,
            shape: isDot ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: isDot ? null : BorderRadius.circular(3),
            border: border != null ? Border.all(color: border!) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _SelectedDayContextCard extends StatelessWidget {
  const _SelectedDayContextCard({
    required this.controller,
    required this.date,
    required this.today,
  });

  final AppController controller;
  final LocalDate date;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final period =
        controller.cycleService.periodCoveringDate(date, referenceToday: today);
    final dayLog = controller.repository.periodDayLogForDate(date);
    final symptoms = controller.repository.symptomsForDate(date);
    final symptomColor = MorphColors.symptom(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.dayContext} · ${l10n.formatDate(date)}',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                if (period != null)
                  TextButton(
                    onPressed: () => EntryDialogs.showPeriodSpanSheet(
                      context,
                      controller,
                      existing: period,
                    ),
                    child: Text(l10n.editPeriod),
                  )
                else
                  TextButton(
                    onPressed: () => EntryDialogs.showPeriodSpanSheet(
                      context,
                      controller,
                      initialStart: date,
                    ),
                    child: Text('+ ${l10n.t('Periode', 'Period')}'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.opacity_outlined,
                color: MorphColors.cycle(context),
              ),
              title: Text(
                '${l10n.bleedingStrength}: ${l10n.flowName(dayLog?.flow ?? FlowIntensity.none)}',
              ),
              subtitle: (dayLog?.note != null && dayLog!.note!.isNotEmpty)
                  ? Text(dayLog.note!)
                  : Text(
                      l10n.t(
                        'Tippen für Blutungsstärke, Spotting & Notiz',
                        'Tap to set bleeding strength, spotting & note',
                      ),
                    ),
              trailing: const Icon(Icons.edit_outlined, size: 20),
              onTap: () => EntryDialogs.showPeriodDayLogSheet(
                context,
                controller,
                date: date,
              ),
            ),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.healing_outlined, size: 18, color: symptomColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.symptomsForDay,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => EntryDialogs.showSymptomSheet(
                    context,
                    controller,
                    date: date,
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(l10n.add),
                ),
              ],
            ),
            if (symptoms.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  l10n.noEntriesYet,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              )
            else
              for (final s in symptoms)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.name),
                  subtitle: s.note != null ? Text(s.note!) : null,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: symptomColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${s.intensity}/10',
                      style: TextStyle(
                        color: symptomColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  onTap: () => EntryDialogs.showSymptomSheet(
                    context,
                    controller,
                    existing: s,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _CycleLengthChartCard extends StatelessWidget {
  const _CycleLengthChartCard({required this.history});

  final List<CycleHistoryRow> history;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final valid = history
        .where((h) => h.cycleLengthDays != null && !h.isExcludedGapOrOutlier)
        .toList()
        .reversed
        .toList();
    if (valid.length < 2) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.t('Verlauf der Zykluslängen', 'Cycle length trend'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            TrendChart(
              points: valid
                  .map(
                    (r) => ChartPoint(
                      date: r.record.startDate,
                      value: r.cycleLengthDays!.toDouble(),
                    ),
                  )
                  .toList(),
              color: MorphColors.cycle(context),
              unit: l10n.t('Tage', 'days'),
              style: TrendChartStyle.line,
              decimals: 0,
              height: 150,
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleHistoryCard extends StatelessWidget {
  const _CycleHistoryCard({
    required this.controller,
    required this.history,
  });

  final AppController controller;
  final List<CycleHistoryRow> history;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.cycleHistory,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            if (history.isEmpty)
              Text(
                l10n.noEntriesYet,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              )
            else
              for (var i = 0; i < history.length; i++) ...[
                _HistoryRowTile(
                  row: history[i],
                  onTap: () => EntryDialogs.showPeriodSpanSheet(
                    context,
                    controller,
                    existing: history[i].record,
                  ),
                ),
                if (i + 1 < history.length) const Divider(),
              ],
          ],
        ),
      ),
    );
  }
}

class _HistoryRowTile extends StatelessWidget {
  const _HistoryRowTile({required this.row, required this.onTap});

  final CycleHistoryRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final r = row.record;
    final spanText = r.endDate != null
        ? '${l10n.formatDate(r.startDate)} – ${l10n.formatDate(r.endDate!)}'
        : '${l10n.formatDate(r.startDate)} (${l10n.ongoing})';

    final details = <String>[];
    if (row.periodDurationDays != null) {
      details.add(
        '${l10n.periodDuration}: ${row.periodDurationDays} ${l10n.t('Tage', 'd')}',
      );
    }
    if (row.cycleLengthDays != null) {
      details.add(
        '${l10n.cycleLength}: ${row.cycleLengthDays} ${l10n.t('Tage', 'd')}'
        '${row.isExcludedGapOrOutlier ? ' (${l10n.excludedGapTag})' : ''}',
      );
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(spanText, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (details.isNotEmpty) Text(details.join(' · ')),
          if (r.note != null && r.note!.isNotEmpty)
            Text(
              r.note!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
