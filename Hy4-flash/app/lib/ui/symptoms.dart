import 'package:flutter/material.dart';

import '../core/model.dart';
import 'app_state.dart';
import 'common.dart';
import 'top_actions.dart';

class SymptomScreen extends StatelessWidget {
  final AppState state;
  const SymptomScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l = state.l10n;
    final names = state.repo.data.symptoms
        .map((s) => s.name)
        .toSet()
        .toList()
      ..sort();
    final filtered = state.repo.data.symptoms
        .where((s) =>
            state.symptomFilter.isEmpty || s.name == state.symptomFilter)
        .toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    final chartValues = filtered
        .take(20)
        .toList()
        .reversed
        .map((s) => s.intensity.toDouble())
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.t('symptomsTitle')),
        actions: [TopActions(state: state)],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l.t('addSymptom'),
        onPressed: () => showSymptomEditor(context, state),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          SectionCard(
            title: l.t('symptomHistory'),
            children: [
              DropdownButtonFormField<String>(
                initialValue:
                    state.symptomFilter.isEmpty ? null : state.symptomFilter,
                decoration: InputDecoration(labelText: l.t('selectSymptom')),
                items: [
                  DropdownMenuItem(value: '', child: Text(l.t('all'))),
                  for (final name in names)
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (value) {
                  state.symptomFilter = value ?? '';
                  state.refresh();
                },
              ),
              const SizedBox(height: 12),
              if (chartValues.isNotEmpty) LineChart(values: chartValues),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('entries'),
            children: filtered.isEmpty
                ? [Text(l.t('noSymptoms'))]
                : [
                    for (final symptom in filtered)
                      ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          child: Text('${symptom.intensity}'),
                        ),
                        title: Text(symptom.name),
                        subtitle: Text(
                          '${dayOf(symptom.at)} ${timeOf(symptom.at)}'
                          '${symptom.note.isEmpty ? '' : ' · ${symptom.note}'}',
                        ),
                        onTap: () =>
                            showSymptomEditor(context, state, symptom: symptom),
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}

Future<void> showSymptomEditor(
  BuildContext context,
  AppState state, {
  SymptomEntry? symptom,
  String? presetDay,
}) async {
  final l = state.l10n;
  final names = state.repo.data.symptoms
      .map((s) => s.name)
      .toSet()
      .toList()
    ..sort();
  final nameController = TextEditingController(text: symptom?.name ?? '');
  final noteController = TextEditingController(text: symptom?.note ?? '');
  var intensity = symptom?.intensity ?? 5;
  var at = symptom?.at ??
      '${presetDay ?? state.selectedDay}T${TimeOfDay.now().hour.toString().padLeft(2, '0')}:${TimeOfDay.now().minute.toString().padLeft(2, '0')}:00';

  final result = await showDialog<Map<String, Object?>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(symptom == null ? l.t('addSymptom') : l.t('edit')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: l.t('symptomName')),
              ),
              if (names.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: [
                    for (final name in names.take(8))
                      ActionChip(
                        label: Text(name),
                        onPressed: () =>
                            nameController.text = name,
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: Text('${l.t('intensity')}: $intensity / 10')),
                  Text('0'),
                  Expanded(
                    flex: 3,
                    child: Slider(
                      value: intensity.toDouble(),
                      min: 0,
                      max: 10,
                      divisions: 10,
                      label: '$intensity',
                      onChanged: (value) =>
                          setState(() => intensity = value.round()),
                    ),
                  ),
                  Text('10'),
                ],
              ),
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
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  labelText: '${l.t('note')} (${l.t('optional')})',
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (symptom != null)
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
              Navigator.pop(context, {
                'action': 'save',
                'name': nameController.text.trim(),
                'intensity': intensity,
                'at': at,
                'note': noteController.text.trim(),
              });
            },
            child: Text(l.t('save')),
          ),
        ],
      ),
    ),
  );
  if (result == null) return;
  if (result['action'] == 'delete') {
    if (symptom != null) await state.deleteSymptom(symptom.id);
    return;
  }
  final name = result['name'] as String;
  if (name.isEmpty) return;
  final entry = SymptomEntry(
    id: symptom?.id ?? newId('sym'),
    name: name,
    intensity: result['intensity'] as int,
    at: result['at'] as String,
    note: result['note'] as String,
  );
  if (symptom == null) {
    await state.addSymptom(entry);
  } else {
    await state.updateSymptom(entry);
  }
}

