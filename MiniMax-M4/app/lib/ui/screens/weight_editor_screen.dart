import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';

/// Gewicht erfassen oder bearbeiten.
class WeightEditorScreen extends StatefulWidget {
  const WeightEditorScreen({
    super.key,
    required this.controller,
    required this.date,
    this.entry,
  });

  final AppController controller;
  final LocalDate date;
  final WeightEntry? entry;

  @override
  State<WeightEditorScreen> createState() => _WeightEditorScreenState();
}

class _WeightEditorScreenState extends State<WeightEditorScreen> {
  late final TextEditingController _value;
  late final TextEditingController _note;
  late LocalDate _date;
  late WeightUnit _unit;
  String? _time;
  String? _error;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _unit = entry?.enteredUnit ?? widget.controller.settings.weightUnit;
    _value = TextEditingController(
      text: entry == null ? '' : decimalInput(entry.enteredValue),
    );
    _note = TextEditingController(text: entry?.note ?? '');
    _date = entry?.date ?? widget.date;
    _time = entry?.time;
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  /// Ein Eintrag am gewählten Tag, der nicht gerade bearbeitet wird.
  WeightEntry? get _conflict {
    final existing = widget.controller.app.weight.onDate(_date);
    if (existing == null) return null;
    if (widget.entry != null && existing.id == widget.entry!.id) return null;
    return existing;
  }

  void _changeUnit(WeightUnit unit) {
    if (unit == _unit) return;
    final current = parseDecimal(_value.text);
    setState(() {
      _unit = unit;
      if (current != null && current > 0) {
        final kg = _unit == WeightUnit.kg
            ? current
            : poundsToKilograms(current);
        final converted = unit == WeightUnit.kg ? kg : kilogramsToPounds(kg);
        _value.text = decimalInput(double.parse(converted.toStringAsFixed(2)));
      }
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final value = parseDecimal(_value.text);
    if (value == null || value <= 0) {
      setState(() => _error = l10n.weightInvalid);
      return;
    }
    setState(() => _error = null);
    final note = _note.text.trim();
    final service = widget.controller.app.weight;
    final entry = widget.entry;
    final saved = await guardSave(
      context,
      () => service.save(
        id: entry?.id,
        date: _date,
        time: _time,
        value: value,
        unit: _unit,
        note: note.isEmpty ? null : note,
        clearNote: note.isEmpty,
      ),
      successMessage: l10n.weightSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final entry = widget.entry;
    if (entry == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.commonDeleteConfirmTitle,
      message: l10n.commonDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final saved = await guardSave(
      context,
      () => widget.controller.app.weight.delete(entry.id),
      successMessage: l10n.weightDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _editConflict(WeightEntry conflict) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => WeightEditorScreen(
          controller: widget.controller,
          date: conflict.date,
          entry: conflict,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.entry == null;
    final conflict = _conflict;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.weightAdd : l10n.weightEdit),
        actions: <Widget>[
          if (!isNew)
            IconButton(
              tooltip: l10n.commonDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          TextField(
            controller: _value,
            autofocus: isNew,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.weightValue,
              suffixText: Labels.weightUnit(l10n, _unit),
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 12),
          SegmentedButton<WeightUnit>(
            segments: WeightUnit.values
                .map(
                  (unit) => ButtonSegment<WeightUnit>(
                    value: unit,
                    label: Text(Labels.weightUnit(l10n, unit)),
                  ),
                )
                .toList(growable: false),
            selected: <WeightUnit>{_unit},
            onSelectionChanged: (selection) => _changeUnit(selection.first),
          ),
          const SizedBox(height: 8),
          DateField(
            label: l10n.commonDate,
            value: _date,
            onChanged: (value) => setState(() => _date = value),
          ),
          TimeField(
            label: l10n.commonTime,
            value: _time,
            onChanged: (value) => setState(() => _time = value),
          ),
          NoteField(controller: _note, label: l10n.commonNote),
          if (conflict != null) ...<Widget>[
            const SizedBox(height: 8),
            Card(
              color: theme.colorScheme.tertiaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.weightDuplicate,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => _editConflict(conflict),
                      child: Text(l10n.weightDuplicateEdit),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(l10n.commonSave),
            onPressed: conflict == null ? _save : null,
          ),
        ],
      ),
    );
  }
}
