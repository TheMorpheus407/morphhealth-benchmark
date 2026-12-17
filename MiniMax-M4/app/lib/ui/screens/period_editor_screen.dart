import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';

/// Periode erfassen oder bearbeiten.
class PeriodEditorScreen extends StatefulWidget {
  const PeriodEditorScreen({
    super.key,
    required this.controller,
    this.period,
    this.initialStart,
  });

  final AppController controller;
  final Period? period;
  final LocalDate? initialStart;

  @override
  State<PeriodEditorScreen> createState() => _PeriodEditorScreenState();
}

class _PeriodEditorScreenState extends State<PeriodEditorScreen> {
  late final TextEditingController _notes;
  late LocalDate _start;
  LocalDate? _end;
  late bool _ongoing;
  FlowIntensity? _flow;

  @override
  void initState() {
    super.initState();
    final period = widget.period;
    _start = period?.startDate ?? widget.initialStart ?? widget.controller.today;
    _end = period?.endDate;
    _ongoing = period?.endDate == null;
    _notes = TextEditingController(text: period?.notes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final notes = _notes.text.trim();
    final service = widget.controller.app.cycle;
    final period = widget.period;
    final saved = await guardSave(
      context,
      () => service.savePeriod(
        id: period?.id,
        startDate: _start,
        endDate: _ongoing ? null : _end,
        clearEndDate: _ongoing,
        flow: _flow,
        notes: notes.isEmpty ? null : notes,
        clearNotes: notes.isEmpty,
      ),
      successMessage: l10n.cyclePeriodSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final period = widget.period;
    if (period == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.cyclePeriodDelete,
      message: l10n.cyclePeriodDeleteConfirm,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    final saved = await guardSave(
      context,
      () => widget.controller.app.cycle.deletePeriod(period.id),
      successMessage: l10n.cyclePeriodDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.period == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.cyclePeriodNew : l10n.cyclePeriodEdit),
        actions: <Widget>[
          if (!isNew)
            IconButton(
              tooltip: l10n.cyclePeriodDelete,
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          DateField(
            label: l10n.cyclePeriodStart,
            value: _start,
            onChanged: (value) => setState(() {
              _start = value;
              if (_end != null && _end!.isBefore(value)) {
                _end = value;
              }
            }),
          ),
          SwitchListTile(
            value: _ongoing,
            onChanged: (value) => setState(() {
              _ongoing = value;
              if (!value && _end == null) {
                _end = _start;
              }
            }),
            title: Text(l10n.cyclePeriodOngoingSwitch),
            contentPadding: EdgeInsets.zero,
          ),
          if (!_ongoing)
            DateField(
              label: l10n.cyclePeriodEnd,
              value: _end ?? _start,
              onChanged: (value) => setState(() => _end = value),
            ),
          const SizedBox(height: 8),
          Text(
            l10n.cycleFlowApply,
            style: theme.textTheme.labelLarge,
          ),
          Text(
            l10n.cycleFlowApplyHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ChoiceChip(
                label: Text(l10n.cycleFlowNone),
                selected: _flow == null,
                onSelected: (_) => setState(() => _flow = null),
              ),
              ...FlowIntensity.values.map(
                (flow) => ChoiceChip(
                  label: Text(Labels.flow(l10n, flow)),
                  selected: _flow == flow,
                  onSelected: (_) => setState(() => _flow = flow),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NoteField(controller: _notes, label: l10n.cyclePeriodNotes),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(l10n.cyclePeriodSave),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}

/// Blutungsstärke eines Tages dokumentieren.
class BleedingEditorScreen extends StatefulWidget {
  const BleedingEditorScreen({
    super.key,
    required this.controller,
    required this.date,
  });

  final AppController controller;
  final LocalDate date;

  @override
  State<BleedingEditorScreen> createState() => _BleedingEditorScreenState();
}

class _BleedingEditorScreenState extends State<BleedingEditorScreen> {
  late final TextEditingController _notes;
  late FlowIntensity _intensity;

  BleedingDay? get _existing => widget.controller.app.cycle.bleedingOn(widget.date);

  @override
  void initState() {
    super.initState();
    final existing = _existing;
    _intensity = existing?.intensity ?? FlowIntensity.medium;
    _notes = TextEditingController(text: existing?.notes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final notes = _notes.text.trim();
    final saved = await guardSave(
      context,
      () => widget.controller.app.cycle.setBleeding(
        date: widget.date,
        intensity: _intensity,
        notes: notes.isEmpty ? null : notes,
        clearNotes: notes.isEmpty,
      ),
      successMessage: l10n.cycleBleedingSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _clear() async {
    final l10n = AppLocalizations.of(context);
    final saved = await guardSave(
      context,
      () => widget.controller.app.cycle.clearBleedingOn(widget.date),
      successMessage: l10n.cycleBleedingCleared,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final existing = _existing;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          existing == null ? l10n.cycleBleedingAdd : l10n.cycleBleedingEdit,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Text(
            l10n.cycleBleedingIntensity,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: FlowIntensity.values.map((flow) {
              return ChoiceChip(
                label: Text(Labels.flow(l10n, flow)),
                selected: _intensity == flow,
                onSelected: (_) => setState(() => _intensity = flow),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 8),
          NoteField(controller: _notes, label: l10n.cycleBleedingNotes),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(l10n.commonSave),
            onPressed: _save,
          ),
          if (existing != null) ...<Widget>[
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.cycleBleedingClear),
              onPressed: _clear,
            ),
          ],
        ],
      ),
    );
  }
}
