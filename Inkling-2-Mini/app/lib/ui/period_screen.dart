import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import '../shared/models.dart';

/// Erfassen/bearbeiten einer Periode.
class PeriodScreen extends StatefulWidget {
  final PeriodRecord? period;

  const PeriodScreen({super.key, this.period});

  @override
  State<PeriodScreen> createState() => _PeriodScreenState();
}

class _PeriodScreenState extends State<PeriodScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _start;
  late String? _end;
  late FlowIntensity _intensity;
  final _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _start = widget.period?.start ?? todayString();
    _end = widget.period?.end;
    _intensity = widget.period?.intensity ?? FlowIntensity.medium;
    _noteController.text = widget.period?.note ?? '';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  String _format(int year, int month, int day) =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool isStart}) async {
    final current = DateTime.parse(isStart ? _start : (_end ?? todayString()));
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2018),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = _format(picked.year, picked.month, picked.day);
        if (_end != null && _end!.compareTo(_start) < 0) _end = null;
      } else {
        _end = _format(picked.year, picked.month, picked.day);
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_end != null && _end!.compareTo(_start) < 0) {
      showSnack(context, context.l10n.t('validation.dateEnd'));
      return;
    }
    final record = PeriodRecord(
      id: widget.period?.id ?? const Uuid().v4(),
      start: _start,
      end: _end,
      intensity: _intensity,
      note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
    );
    context.store.setPeriod(record).then((_) {
      if (!mounted) return;
      showSnack(context, context.l10n.t(widget.period == null ? 'toast.periodAdded' : 'toast.periodUpdated'));
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.period == null ? l10n.t('cycle.addPeriod') : l10n.t('cycle.editPeriod')),
        actions: [
          TextButton(onPressed: _save, child: Text(l10n.t('common.save'))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            GestureDetector(
              onTap: () => _pickDate(isStart: true),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.t('validation.periodStart'),
                  border: const OutlineInputBorder(),
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Text(_start),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _pickDate(isStart: false),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: l10n.t('cycle.notKnownEnd'),
                  border: const OutlineInputBorder(),
                  suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                ),
                child: Text(_end ?? l10n.t('cycle.ongoing')),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Switch(
                  value: _end != null,
                  onChanged: (v) => setState(() => _end = v ? todayString() : null),
                ),
                Text(l10n.t('cycle.notKnownEnd')),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.t('cycle.spot'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final intensity in FlowIntensity.values)
                  ChoiceChip(
                    label: Text(l10n.t('cycle.${flowIntensityName(intensity)}')),
                    selected: _intensity == intensity,
                    onSelected: (_) => setState(() => _intensity = intensity),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.t('common.note'),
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
