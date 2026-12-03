import 'package:flutter/material.dart';

import '../core/cycle.dart';
import '../core/i18n.dart';
import 'symptoms.dart';
import '../core/model.dart';
import 'app_state.dart';
import 'common.dart';
import 'top_actions.dart';

class CycleScreen extends StatefulWidget {
  final AppState state;
  const CycleScreen({super.key, required this.state});

  @override
  State<CycleScreen> createState() => _CycleScreenState();
}

class _CycleScreenState extends State<CycleScreen> {
  late DateTime month;

  @override
  void initState() {
    super.initState();
    final selected = parseDate(widget.state.selectedDay) ?? DateTime.now();
    month = DateTime(selected.year, selected.month, 1);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l = state.l10n;
    final forecast = state.forecast(state.selectedDay);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('cycleTitle')),
        actions: [TopActions(state: state)],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.t('addPeriod'),
        onPressed: () => showPeriodEditor(context, state),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          SectionCard(
            title: l.t('forecast'),
            children: [
              Row(
                children: [
                  Expanded(child: Text(l.phase(forecast.phase))),
                  Chip(
                    label: Text(l.confidence(forecast.confidence)),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _fact(l.t('lastStart'), forecast.lastStart ?? l.t('none')),
              _fact(l.t('nextStart'), forecast.predictedStart ?? l.t('none')),
              _fact(
                l.t('window'),
                forecast.windowStart == null
                    ? l.t('none')
                    : '${forecast.windowStart} – ${forecast.windowEnd}',
              ),
              _fact(
                l.t('avgCycle'),
                '${fmt(forecast.averageCycleDays)} ${l.t('days')}',
              ),
              _fact(
                l.t('avgPeriod'),
                '${fmt(forecast.averagePeriodDays)} ${l.t('days')}',
              ),
              _fact(
                l.t('variability'),
                '± ${fmt(forecast.variabilityDays)} ${l.t('days')}',
              ),
              _fact(
                l.t('dayOfCycle'),
                forecast.dayOfCycle?.toString() ?? l.t('none'),
              ),
              ExpansionTile(
                title: Text(l.t('forecastExplanation')),
                children: [
                  Text(l.isGerman
                      ? forecast.explanationDe
                      : forecast.explanationEn),
                  const SizedBox(height: 8),
                  Text(
                    l.t('disclaimerCycle'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('periodCalendar'),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: l.t('back'),
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() {
                      month = DateTime(month.year, month.month - 1, 1);
                    }),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        '${l.months[month.month - 1]} ${month.year}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.t('next'),
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() {
                      month = DateTime(month.year, month.month + 1, 1);
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final day in l.weekdays)
                    Expanded(
                      child: Center(
                        child: Text(day,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ),
                ],
              ),
              _calendar(state, forecast, l),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  _legend(Icons.circle, l.t('sectionCycle')),
                  _legend(Icons.circle_outlined, l.t('nextStart')),
                  _legend(Icons.more_horiz, l.t('symptomsTitle')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: '${formatDay(state.selectedDay, l)} · ${l.t('symptomsOfDay')}',
            trailing: IconButton(
              tooltip: l.t('addSymptom'),
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => showSymptomEditor(context, state),
            ),
            children: [
              for (final symptom in state.repo.data.symptoms
                  .where((s) => dayOf(s.at) == state.selectedDay))
                ListTile(
                  dense: true,
                  title: Text(symptom.name),
                  subtitle: Text('${symptom.intensity}/10'),
                  onTap: () =>
                      showSymptomEditor(context, state, symptom: symptom),
                ),
              if (state.repo.data.symptoms
                  .where((s) => dayOf(s.at) == state.selectedDay)
                  .isEmpty)
                Text(l.t('noData')),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('periods'),
            children: state.repo.data.periods.isEmpty
                ? [Text(l.t('noData'))]
                : [
                    for (final period in state.repo.data.periods.toList()
                      ..sort((a, b) => b.start.compareTo(a.start)))
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.bloodtype_outlined),
                        title: Text(
                          '${period.start}${period.end == null ? ' · ${l.t('openPeriod')}' : ' – ${period.end}'}',
                        ),
                        subtitle: Text(l.flow(period.flow) +
                            (period.note.isEmpty ? '' : ' · ${period.note}')),
                        onTap: () =>
                            showPeriodEditor(context, state, period: period),
                      ),
                  ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              l.t('disclaimerCycle'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(IconData icon, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), Text(label)],
      );

  Widget _fact(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _calendar(
      AppState state, CycleAssessment forecast, L10n l) {
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final offset = (first.weekday - 1) % 7;
    final cells = <Widget>[];
    for (var i = 0; i < offset; i++) {
      cells.add(const SizedBox(height: 48));
    }
    final periods = state.repo.data.periods;
    final symptomDays = state.repo.data.symptoms
        .map((s) => dayOf(s.at))
        .toSet();
    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(month.year, month.month, day);
      final key = dateKey(date);
      final inPeriod = isPeriodDay(key, periods);
      final inWindow = forecast.windowStart != null &&
          key.compareTo(forecast.windowStart as String) >= 0 &&
          key.compareTo(forecast.windowEnd as String) <= 0;
      final isSelected = key == state.selectedDay;
      final isToday = key == dateKey(DateTime.now());
      cells.add(
        SizedBox(
          height: 48,
          child: InkWell(
            onTap: () => state.selectDay(key),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Theme.of(context).colorScheme.primaryContainer
                    : inPeriod
                        ? Theme.of(context).colorScheme.errorContainer
                        : Colors.transparent,
                border: inWindow || isToday
                    ? Border.all(
                        color: inWindow
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outline,
                        width: 2,
                      )
                    : null,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Text('$day'),
                  if (symptomDays.contains(key))
                    const Positioned(
                      bottom: 3,
                      child: Icon(Icons.more_horiz, size: 12),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: cells,
    );
  }
}

Future<void> showPeriodEditor(BuildContext context, AppState state,
    {PeriodEntry? period}) async {
  final l = state.l10n;
  final startController =
      TextEditingController(text: period?.start ?? state.selectedDay);
  final endController = TextEditingController(text: period?.end ?? '');
  final noteController = TextEditingController(text: period?.note ?? '');
  String flow = period?.flow ?? 'medium';
  bool ongoing = period?.end == null;

  await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(period == null ? l.t('addPeriod') : l.t('edit')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: startController,
                decoration: InputDecoration(labelText: '${l.t('start')} (YYYY-MM-DD)'),
              ),
              CheckboxListTile(
                value: ongoing,
                title: Text(l.t('openPeriod')),
                onChanged: (value) => setState(() => ongoing = value ?? false),
              ),
              if (!ongoing)
                TextField(
                  controller: endController,
                  decoration: InputDecoration(labelText: '${l.t('end')} (YYYY-MM-DD)'),
                ),
              DropdownButtonFormField<String>(
                initialValue: flow,
                decoration: InputDecoration(labelText: l.t('flow')),
                items: [
                  for (final option in const ['spotting', 'light', 'medium', 'heavy'])
                    DropdownMenuItem(value: option, child: Text(l.flow(option))),
                ],
                onChanged: (value) => setState(() => flow = value ?? 'medium'),
              ),
              TextField(
                controller: noteController,
                decoration: InputDecoration(labelText: l.t('notes')),
              ),
            ],
          ),
        ),
        actions: [
          if (period != null)
            TextButton(
              onPressed: () async {
                final ok = await confirmDialog(context, l.t('deleteConfirm'), l);
                if (ok && context.mounted) {
                  Navigator.pop(context, false);
                  await state.deletePeriod(period.id);
                }
              },
              child: Text(l.t('delete')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              final start = parseDate(startController.text);
              final end = ongoing ? null : parseDate(endController.text);
              if (start == null) return;
              if (end != null && end.isBefore(start)) return;
              final entry = PeriodEntry(
                id: period?.id ?? newId('per'),
                start: dateKey(start),
                end: end == null ? null : dateKey(end),
                flow: flow,
                note: noteController.text.trim(),
              );
              Navigator.pop(context, true);
              if (period == null) {
                state.addPeriod(entry);
              } else {
                state.updatePeriod(entry);
              }
            },
            child: Text(l.t('save')),
          ),
        ],
      ),
    ),
  );
}
