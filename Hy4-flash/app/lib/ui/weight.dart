import 'package:flutter/material.dart';

import '../core/cycle.dart';
import '../core/model.dart';
import 'app_state.dart';
import 'common.dart';
import 'top_actions.dart';

class WeightScreen extends StatelessWidget {
  final AppState state;
  const WeightScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l = state.l10n;
    final day = state.selectedDay;
    final entries = state.repo.data.weights.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final todayEntries = entries.where((e) => e.date == day).toList();
    final values = entries.take(30).toList().reversed.map((e) => display(state, e.kg)).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('weightTitle')),
        actions: [
          TopActions(state: state),
          IconButton(
            tooltip: l.t('weightUnit'),
            icon: const Icon(Icons.swap_horiz),
            onPressed: () => state.updateSettings(
              state.settings.copyWith(
                weightUnit: state.settings.weightUnit == 'kg' ? 'lb' : 'kg',
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.t('addWeight'),
        onPressed: () => showWeightEditor(context, state, date: day),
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
            title: formatDay(day, l),
            children: [
              if (todayEntries.isEmpty) Text(l.t('noData')),
              for (final entry in todayEntries)
                ListTile(
                  dense: true,
                  title: Text('${fmt(display(state, entry.kg))} ${unit(state)}'),
                  subtitle: entry.note.isEmpty ? null : Text(entry.note),
                  onTap: () => showWeightEditor(context, state, entry: entry),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showWeightEditor(context, state, date: day),
                  icon: const Icon(Icons.add),
                  label: Text(l.t('addWeight')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('weightHistory'),
            children: [
              if (values.isEmpty) Text(l.t('noWeights')),
              if (values.isNotEmpty) LineChart(values: values),
              if (entries.isEmpty) Text(l.t('noWeights')),
              for (final entry in entries)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.monitor_weight_outlined),
                  title: Text(entry.date),
                  trailing: Text(
                    '${fmt(display(state, entry.kg))} ${unit(state)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  onTap: () => showWeightEditor(context, state, entry: entry),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

String unit(AppState state) => state.settings.weightUnit;

double display(AppState state, double kg) =>
    state.settings.weightUnit == 'lb' ? kg * 2.2046226218 : kg;

double toKg(AppState state, double value) =>
    state.settings.weightUnit == 'lb' ? value / 2.2046226218 : value;

Future<void> showWeightEditor(
  BuildContext context,
  AppState state, {
  WeightEntry? entry,
  String? date,
}) async {
  final l = state.l10n;
  final unitName = unit(state);
  final dateController =
      TextEditingController(text: entry?.date ?? date ?? state.selectedDay);
  final weightController = TextEditingController(
    text: entry == null ? '' : fmt(display(state, entry.kg), 2),
  );
  final noteController = TextEditingController(text: entry?.note ?? '');

  final result = await showDialog<Map<String, Object?>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(entry == null ? l.t('addWeight') : l.t('edit')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: dateController,
            decoration: InputDecoration(labelText: '${l.t('date')} (YYYY-MM-DD)'),
          ),
          TextField(
            controller: weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: unitName),
          ),
          TextField(
            controller: noteController,
            decoration: InputDecoration(labelText: l.t('note')),
          ),
        ],
      ),
      actions: [
        if (entry != null)
          TextButton(
            onPressed: () async {
              final ok = await confirmDialog(context, l.t('deleteConfirm'), l);
              if (ok && context.mounted) {
                Navigator.pop(context, {'action': 'delete'});
              }
            },
            child: Text(l.t('delete')),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () {
            final value = parseNum(weightController.text);
            final day = parseDate(dateController.text);
            if (value == null || value <= 0 || day == null) return;
            Navigator.pop(context, {
              'action': 'save',
              'date': dateKey(day),
              'kg': toKg(state, value),
              'note': noteController.text.trim(),
            });
          },
          child: Text(l.t('save')),
        ),
      ],
    ),
  );
  if (result == null) return;
  if (result['action'] == 'delete') {
    if (entry != null) await state.deleteWeight(entry.id);
    return;
  }
  final updated = WeightEntry(
    id: entry?.id ?? newId('wt'),
    date: result['date'] as String,
    kg: result['kg'] as double,
    note: result['note'] as String,
  );
  if (entry == null) {
    await state.addWeight(updated);
  } else {
    await state.updateWeight(updated);
  }
}
