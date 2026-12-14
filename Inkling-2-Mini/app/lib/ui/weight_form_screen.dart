import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import '../shared/models.dart';

/// Neuer Gewichtseintrag / Bearbeitung existierender.
class WeightFormScreen extends StatefulWidget {
  final WeightEntry? entry;

  const WeightFormScreen({super.key, this.entry});

  @override
  State<WeightFormScreen> createState() => _WeightFormScreenState();
}

class _WeightFormScreenState extends State<WeightFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weightController;
  late String _date;
  String? _time;

  @override
  void initState() {
    super.initState();
    final units = context.store.data.settings.weightUnit;
    final w = widget.entry;
    final value = w == null ? 0.0 : (units == 'lb' ? w.kg * 2.20462 : w.kg);
    _weightController = TextEditingController(text: w == null ? '' : value.toStringAsFixed(1));
    _date = w?.date ?? todayString();
    _time = w?.time;
  }

  @override
  void dispose() {
    _weightController.dispose();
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

  String _nowTime() {
    final now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final units = context.store.data.settings.weightUnit;
    final value = double.tryParse(_weightController.text.trim().replaceAll(',', '.'))!;
    final kg = units == 'lb' ? value / 2.20462 : value;
    final record = WeightEntry(
      id: widget.entry?.id ?? const Uuid().v4(),
      date: _date,
      kg: kg,
      time: _time ?? _nowTime(),
    );
    context.store.setWeight(record).then((_) {
      if (!mounted) return;
      showSnack(context, context.l10n.t(widget.entry == null ? 'toast.weightAdded' : 'toast.weightUpdated'));
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final units = context.store.data.settings.weightUnit;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.entry == null ? l10n.t('weight.addWeight') : l10n.t('weight.editWeight')),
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
            const SizedBox(height: 12),
            TextFormField(
              controller: _weightController,
              decoration: InputDecoration(
                labelText: l10n.t('validation.weightUnit') + ' (${units == 'lb' ? 'lb' : 'kg'})',
                suffixText: units,
                border: const OutlineInputBorder(),
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                final n = double.tryParse(v?.trim().replaceAll(',', '.') ?? '');
                if (n == null || n <= 0) return l10n.t('validation.weight');
                return null;
              },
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
