import 'package:flutter/material.dart';

import '../ui/common.dart';
import 'widgets.dart';

class WeightPage extends StatefulWidget {
  const WeightPage({super.key});

  @override
  State<WeightPage> createState() => _WeightPageState();
}

class _WeightPageState extends State<WeightPage> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final unit = state.settings['weightUnit'] as String;
    final entries = state.rows('weights');
    final day = state.onDay('weights', state.date);
    final byDay = {
      for (final entry in entries)
        entry['date'] as String: weightInUnit(
          entry['kg'] as num,
          unit,
        ).toDouble(),
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const DayBar(),
        const SizedBox(height: 18),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: () => openWeightEditor(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(tr(context, 'Gewicht erfassen', 'Log weight')),
            ),
            Semantics(
              label: tr(context, 'Gewichtseinheit', 'Weight unit'),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'kg', label: Text('kg')),
                  ButtonSegment(value: 'lb', label: Text('lb')),
                ],
                selected: {unit},
                onSelectionChanged: (selected) => trackingAction(
                  context,
                  () => state.setSettings({'weightUnit': selected.first}),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        TrackingSection(tr(context, 'Einträge am Tag', 'Entries for the day')),
        if (day.isEmpty)
          TrackingHint(
            tr(
              context,
              'Für diesen Tag ist kein Gewicht erfasst.',
              'No weight logged for this day.',
            ),
            icon: Icons.monitor_weight_outlined,
          )
        else
          TrackingPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final entry in day)
                  MeasurementTile(
                    section: 'weights',
                    entry: entry,
                    onTap: () => openWeightEditor(context, entry: entry),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        TrackingTrend(
          values: byDay,
          endDate: state.date,
          days: _days,
          onDays: (value) => setState(() => _days = value),
          label: tr(context, 'Gewichtsverlauf', 'Weight trend'),
          unit: unit,
        ),
      ],
    );
  }
}

class SymptomsPage extends StatefulWidget {
  const SymptomsPage({super.key});

  @override
  State<SymptomsPage> createState() => _SymptomsPageState();
}

class _SymptomsPageState extends State<SymptomsPage> {
  int _days = 7;
  String? _symptom;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final entries = state.rows('symptoms');
    final day = state.onDay('symptoms', state.date).toList()
      ..sort(_newestTimeFirst);
    final names = _symptomNames(entries);
    final selected = names.containsKey(_symptom)
        ? _symptom
        : names.keys.firstOrNull;
    final byDay = <String, (int, int)>{};
    if (selected != null) {
      for (final entry in entries) {
        if ((entry['name'] as String).toLowerCase() != selected) continue;
        final date = entry['date'] as String;
        final (sum, count) = byDay[date] ?? (0, 0);
        byDay[date] = (sum + (entry['intensity'] as num).toInt(), count + 1);
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const DayBar(),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: () => openSymptomEditor(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr(context, 'Symptom erfassen', 'Log symptom')),
          ),
        ),
        const SizedBox(height: 18),
        TrackingSection(tr(context, 'Einträge am Tag', 'Entries for the day')),
        if (day.isEmpty)
          TrackingHint(
            tr(
              context,
              'Für diesen Tag sind keine Symptome erfasst.',
              'No symptoms logged for this day.',
            ),
            icon: Icons.spa_outlined,
          )
        else
          TrackingPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final entry in day)
                  MeasurementTile(
                    section: 'symptoms',
                    entry: entry,
                    onTap: () => openSymptomEditor(context, entry: entry),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 20),
        TrackingSection(
          tr(context, 'Verlauf nach Symptom', 'Trend by symptom'),
        ),
        if (selected == null)
          TrackingHint(
            tr(
              context,
              'Hier erscheint der Verlauf erfasster Symptome.',
              'Your logged symptoms will show a trend here.',
            ),
            icon: Icons.show_chart_rounded,
          )
        else ...[
          DropdownButtonFormField<String>(
            key: ValueKey(selected),
            initialValue: selected,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(context, 'Symptom auswählen', 'Choose symptom'),
            ),
            items: [
              for (final name in names.entries)
                DropdownMenuItem(
                  value: name.key,
                  child: Text(name.value, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => setState(() => _symptom = value),
          ),
          const SizedBox(height: 12),
          TrackingTrend(
            values: {
              for (final entry in byDay.entries)
                entry.key: entry.value.$1 / entry.value.$2,
            },
            endDate: state.date,
            days: _days,
            onDays: (value) => setState(() => _days = value),
            label: tr(
              context,
              'Mittlere Intensität pro Tag',
              'Average daily intensity',
            ),
            minimum: 0,
            maximum: 10,
          ),
        ],
      ],
    );
  }
}

Map<String, String> _symptomNames(Iterable<Json> entries) {
  final byName = {
    for (final entry in entries)
      (entry['name'] as String).toLowerCase(): entry['name'] as String,
  };
  final keys = byName.keys.toList()..sort();
  return {for (final name in keys) name: byName[name]!};
}

int _newestTimeFirst(Json a, Json b) =>
    ((b['time'] as String?) ?? '').compareTo((a['time'] as String?) ?? '');

class MeasurementTile extends StatelessWidget {
  const MeasurementTile({
    super.key,
    required this.section,
    required this.entry,
    required this.onTap,
    this.showDate = false,
  });

  final String section;
  final Json entry;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final isWeight = section == 'weights';
    final unit = AppState.of(context).settings['weightUnit'] as String;
    final date = entry['date'] as String;
    final title = isWeight
        ? '${localizedNumber(context, weightInUnit(entry['kg'] as num, unit), decimals: 2)} $unit'
        : entry['name'] as String;
    final details = [
      if (showDate) displayDate(context, date),
      if (entry['time'] case final String time)
        trackingDisplayTime(context, time),
      if (!isWeight)
        tr(
          context,
          'Intensität ${entry['intensity']} von 10',
          'Intensity ${entry['intensity']} out of 10',
        ),
      if (entry['note'] case final String note) note,
    ];

    return ListTile(
      leading: Icon(
        isWeight ? Icons.monitor_weight_outlined : Icons.spa_outlined,
      ),
      title: Text(title),
      subtitle: details.isEmpty ? null : Text(details.join(' · ')),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

Future<void> openWeightEditor(
  BuildContext context, {
  Json? entry,
  String? date,
}) {
  final state = AppState.of(context);
  return openTrackingPage(
    context,
    _WeightEditor(
      entry: entry,
      date: entry?['date'] as String? ?? date ?? state.date,
      unit: state.settings['weightUnit'] as String,
    ),
  );
}

class _WeightEditor extends StatefulWidget {
  const _WeightEditor({
    required this.entry,
    required this.date,
    required this.unit,
  });

  final Json? entry;
  final String date;
  final String unit;

  @override
  State<_WeightEditor> createState() => _WeightEditorState();
}

class _WeightEditorState extends State<_WeightEditor> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  late String _date = widget.date;
  late String _unit = widget.unit;
  bool _saving = false;
  bool _populated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_populated) return;
    _populated = true;
    if (widget.entry?['kg'] case final num kg) {
      _amount.text = _weightText(kg, _unit);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  String _weightText(num kg, String unit) {
    final amount = weightInUnit(kg, unit);
    final rounded = localizedNumber(context, amount, decimals: 4);
    return amount > 0 && rounded == '0'
        ? numberInput(context, amount)
        : rounded;
  }

  void _changeUnit(String next) {
    final amount = parseInput(_amount.text);
    if (amount != null) {
      _amount.text = _weightText(weightInKg(amount, _unit), next);
    }
    setState(() => _unit = next);
  }

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) return;
    final state = AppState.of(context);
    final entered = parseInput(_amount.text)!;
    final original = widget.entry?['kg'] as num?;
    final originalStillDisplayed =
        original != null && _amount.text == _weightText(original, _unit);
    await _run(
      () => state.put('weights', {
        'id': widget.entry?['id'] ?? newId(),
        'kg': originalStillDisplayed ? original : weightInKg(entered, _unit),
        'date': _date,
      }),
    );
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    if (!await confirmTrackingDelete(context) || !mounted) return;
    await _run(() => state.remove('weights', widget.entry!['id'] as String));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    final ok = await trackingAction(context, action);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return TrackingEditor(
      title: widget.entry == null
          ? tr(context, 'Gewicht erfassen', 'Log weight')
          : tr(context, 'Gewicht bearbeiten', 'Edit weight'),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      onDelete: widget.entry == null ? null : _delete,
      children: [
        TrackingNumberField(
          controller: _amount,
          label: tr(context, 'Gewicht', 'Weight'),
          unit: _unit,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'kg', label: Text('kg')),
              ButtonSegment(value: 'lb', label: Text('lb')),
            ],
            selected: {_unit},
            onSelectionChanged: (selected) => _changeUnit(selected.first),
          ),
        ),
        const SizedBox(height: 16),
        TrackingDateTimeFields(
          date: _date,
          onDate: (date) => setState(() => _date = date),
        ),
      ],
    );
  }
}

Future<void> openSymptomEditor(
  BuildContext context, {
  Json? entry,
  String? date,
}) {
  final state = AppState.of(context);
  return openTrackingPage(
    context,
    _SymptomEditor(
      entry: entry,
      date: entry?['date'] as String? ?? date ?? state.date,
      nameSuggestions: _symptomNames(state.rows('symptoms')).values.toList(),
    ),
  );
}

class _SymptomEditor extends StatefulWidget {
  const _SymptomEditor({
    required this.entry,
    required this.date,
    required this.nameSuggestions,
  });

  final Json? entry;
  final String date;
  final List<String> nameSuggestions;

  @override
  State<_SymptomEditor> createState() => _SymptomEditorState();
}

class _SymptomEditorState extends State<_SymptomEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.entry?['name'] as String?,
  );
  late final _note = TextEditingController(
    text: widget.entry?['note'] as String?,
  );
  late String _date = widget.date;
  late String? _time = widget.entry == null
      ? trackingTimeNow()
      : widget.entry!['time'] as String?;
  late int _intensity = (widget.entry?['intensity'] as num?)?.toInt() ?? 0;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) return;
    final state = AppState.of(context);
    await _run(
      () => state.put('symptoms', {
        'id': widget.entry?['id'] ?? newId(),
        'name': _name.text.trim(),
        'intensity': _intensity,
        'date': _date,
        if (_time != null) 'time': _time,
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      }),
    );
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    if (!await confirmTrackingDelete(context) || !mounted) return;
    await _run(() => state.remove('symptoms', widget.entry!['id'] as String));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    final ok = await trackingAction(context, action);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return TrackingEditor(
      title: widget.entry == null
          ? tr(context, 'Symptom erfassen', 'Log symptom')
          : tr(context, 'Symptom bearbeiten', 'Edit symptom'),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      onDelete: widget.entry == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: tr(context, 'Symptomname', 'Symptom name'),
          ),
          maxLength: 400,
          validator: (value) => (value ?? '').trim().isEmpty
              ? tr(context, 'Gib einen Namen ein.', 'Enter a name.')
              : null,
        ),
        if (widget.entry == null && widget.nameSuggestions.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final name in widget.nameSuggestions.take(5))
                ActionChip(
                  label: Text(name, overflow: TextOverflow.ellipsis),
                  onPressed: () => _name.text = name,
                ),
            ],
          ),
        const SizedBox(height: 14),
        TrackingPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(
                  context,
                  'Intensität $_intensity von 10',
                  'Intensity $_intensity out of 10',
                ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Slider(
                value: _intensity.toDouble(),
                max: 10,
                divisions: 10,
                label: '$_intensity',
                semanticFormatterCallback: (value) => tr(
                  context,
                  'Intensität ${value.toInt()} von 10',
                  'Intensity ${value.toInt()} out of 10',
                ),
                onChanged: (value) =>
                    setState(() => _intensity = value.toInt()),
              ),
              Row(
                children: [
                  Expanded(child: Text(tr(context, '0 · Keine', '0 · None'))),
                  Text(tr(context, '10 · Sehr stark', '10 · Very strong')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TrackingDateTimeFields(
          date: _date,
          onDate: (date) => setState(() => _date = date),
          time: _time,
          onTime: (time) => setState(() => _time = time),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          minLines: 2,
          maxLines: 5,
          maxLength: 10000,
          decoration: InputDecoration(
            labelText: tr(context, 'Notiz (optional)', 'Note (optional)'),
          ),
        ),
      ],
    );
  }
}
