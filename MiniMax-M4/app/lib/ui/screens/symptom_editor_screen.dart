import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';

/// Symptom erfassen oder bearbeiten.
class SymptomEditorScreen extends StatefulWidget {
  const SymptomEditorScreen({
    super.key,
    required this.controller,
    required this.date,
    this.entry,
  });

  final AppController controller;
  final LocalDate date;
  final SymptomEntry? entry;

  @override
  State<SymptomEditorScreen> createState() => _SymptomEditorScreenState();
}

class _SymptomEditorScreenState extends State<SymptomEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _note;
  late LocalDate _date;
  late int _intensity;
  String? _time;
  String? _error;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _name = TextEditingController(text: entry?.name ?? '');
    _note = TextEditingController(text: entry?.note ?? '');
    _date = entry?.date ?? widget.date;
    _time = entry?.time;
    _intensity = entry?.intensity ?? 5;
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = l10n.symptomNameRequired);
      return;
    }
    setState(() => _error = null);
    final note = _note.text.trim();
    final service = widget.controller.app.symptoms;
    final entry = widget.entry;
    final saved = await guardSave(
      context,
      () => service.save(
        id: entry?.id,
        name: name,
        intensity: _intensity,
        date: _date,
        time: _time,
        clearTime: _time == null,
        note: note.isEmpty ? null : note,
        clearNote: note.isEmpty,
      ),
      successMessage: l10n.symptomSaved,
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
      () => widget.controller.app.symptoms.delete(entry.id),
      successMessage: l10n.symptomDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.entry == null;
    final knownNames = widget.controller.app.symptoms.knownNames(limit: 10);
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.symptomAdd : l10n.symptomEdit),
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
            controller: _name,
            autofocus: isNew,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.symptomName,
              hintText: l10n.symptomNameHint,
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          if (knownNames.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              l10n.symptomKnownNames,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: knownNames.map((name) {
                return ActionChip(
                  label: Text(name),
                  onPressed: () {
                    setState(() {
                      _name.text = name;
                      _error = null;
                    });
                  },
                );
              }).toList(growable: false),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            l10n.symptomIntensity,
            style: theme.textTheme.labelLarge,
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  label: l10n.symptomIntensity,
                  child: Slider(
                    value: _intensity.toDouble(),
                    min: 0,
                    max: 10,
                    divisions: 10,
                    label: l10n.symptomIntensityValue(_intensity.toString()),
                    onChanged: (value) =>
                        setState(() => _intensity = value.round()),
                  ),
                ),
              ),
              SizedBox(
                width: 72,
                child: Text(
                  l10n.symptomIntensityValue(_intensity.toString()),
                  textAlign: TextAlign.end,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.symptomIntensity0,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.symptomIntensity10,
                  textAlign: TextAlign.end,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          IntensityBar(value: _intensity),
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
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(l10n.commonSave),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
