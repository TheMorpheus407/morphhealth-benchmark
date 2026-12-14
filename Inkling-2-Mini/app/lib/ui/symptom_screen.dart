import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import '../shared/models.dart';

/// Neues Symptom / Bearbeitung.
class SymptomScreen extends StatefulWidget {
  final SymptomEntry? entry;

  const SymptomScreen({super.key, this.entry});

  @override
  State<SymptomScreen> createState() => _SymptomScreenState();
}

class _SymptomScreenState extends State<SymptomScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _noteController;
  late int _intensity;
  late String _date;
  String? _time;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.entry?.name ?? '');
    _noteController = TextEditingController(text: widget.entry?.note ?? '');
    _intensity = widget.entry?.intensity ?? 3;
    _date = widget.entry?.date ?? todayString();
    _time = widget.entry?.time;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = DateTime.parse(_date);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2018),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _date = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickTime() async {
    final parts = (_time ?? nowTime()).split(':');
    final h = int.tryParse(parts[0]) ?? 12;
    final m = int.tryParse(parts[1]) ?? 0;
    final picked = await showTimePicker(context: context, initialTime: TimeOfDay(hour: h, minute: m));
    if (picked != null) {
      setState(() {
        _time = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final record = SymptomEntry(
      id: widget.entry?.id ?? const Uuid().v4(),
      name: name,
      intensity: _intensity,
      date: _date,
      time: _time,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );
    context.store.setSymptom(record).then((_) {
      if (!mounted) return;
      showSnack(context, context.l10n.t(widget.entry == null ? 'toast.symptomAdded' : 'toast.symptomUpdated'));
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? l10n.t('symptoms.addSymptom') : l10n.t('symptoms.editSymptom')),
        actions: [
          TextButton(onPressed: _save, child: Text(l10n.t('common.save'))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: InputDecoration(labelText: l10n.t('common.name'), border: const OutlineInputBorder()),
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.t('validation.name') : null,
            ),
            const SizedBox(height: 20),
            Text('${l10n.t('common.intensity')}: $_intensity/10', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
            Slider(
              value: _intensity.toDouble(),
              min: 0,
              max: 10,
              divisions: 10,
              label: _intensity.toString(),
              onChanged: (v) => setState(() => _intensity = v.round()),
            ),
            Text(l10n.t('symptoms.intensityLabel'), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.t('common.date'),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(_date),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.t('common.time'),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.access_time, size: 18),
                      ),
                      child: Text(_time ?? '—'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.t('validation.symptomNote'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.t('common.save')),
            ),
          ],
        ),
      ),
    );
  }
}
