import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';

/// Wassermenge erfassen oder bearbeiten.
class WaterEditorScreen extends StatefulWidget {
  const WaterEditorScreen({
    super.key,
    required this.controller,
    required this.date,
    this.log,
  });

  final AppController controller;
  final LocalDate date;
  final WaterLog? log;

  @override
  State<WaterEditorScreen> createState() => _WaterEditorScreenState();
}

class _WaterEditorScreenState extends State<WaterEditorScreen> {
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late LocalDate _date;
  String? _time;
  String? _error;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _amount = TextEditingController(
      text: log == null ? '' : decimalInput(log.amountMl),
    );
    _note = TextEditingController(text: log?.note ?? '');
    _date = log?.date ?? widget.date;
    _time = log?.time;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final amount = parseDecimal(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = l10n.commonInvalidNumber);
      return;
    }
    setState(() => _error = null);
    final note = _note.text.trim();
    final nutrition = widget.controller.app.nutrition;
    final log = widget.log;
    final saved = await guardSave(
      context,
      () async {
        if (log == null) {
          await nutrition.addWater(
            date: _date,
            time: _time,
            amountMl: amount,
            note: note.isEmpty ? null : note,
          );
        } else {
          await nutrition.updateWater(
            id: log.id,
            date: _date,
            time: _time,
            clearTime: _time == null,
            amountMl: amount,
            note: note.isEmpty ? null : note,
            clearNote: note.isEmpty,
          );
        }
      },
      successMessage: l10n.nutritionWaterSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final log = widget.log;
    if (log == null) return;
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
      () => widget.controller.app.nutrition.deleteWater(log.id),
      successMessage: l10n.nutritionWaterDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.log == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? l10n.nutritionWaterAdd : l10n.nutritionWaterEdit),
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
          Text(
            l10n.nutritionWaterQuick,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: NutritionService.waterQuickAmounts.map((amount) {
              return ActionChip(
                label: Text('${decimalInput(amount)} ml'),
                onPressed: () {
                  setState(() {
                    _amount.text = decimalInput(amount);
                    _error = null;
                  });
                },
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            autofocus: isNew,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.nutritionWaterAmount,
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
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

/// Zusätzlich aufgenommenes Koffein erfassen oder bearbeiten.
class CaffeineEditorScreen extends StatefulWidget {
  const CaffeineEditorScreen({
    super.key,
    required this.controller,
    required this.date,
    this.log,
  });

  final AppController controller;
  final LocalDate date;
  final CaffeineLog? log;

  @override
  State<CaffeineEditorScreen> createState() => _CaffeineEditorScreenState();
}

class _CaffeineEditorScreenState extends State<CaffeineEditorScreen> {
  static const List<(String, double)> _presets = <(String, double)>[
    ('Tee', 30),
    ('Espresso', 60),
    ('Kaffee', 90),
    ('Energydrink', 160),
  ];

  late final TextEditingController _amount;
  late final TextEditingController _label;
  late final TextEditingController _note;
  late LocalDate _date;
  String? _time;
  String? _error;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _amount = TextEditingController(
      text: log == null ? '' : decimalInput(log.amountMg),
    );
    _label = TextEditingController(text: log?.label ?? '');
    _note = TextEditingController(text: log?.note ?? '');
    _date = log?.date ?? widget.date;
    _time = log?.time;
  }

  @override
  void dispose() {
    _amount.dispose();
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final amount = parseDecimal(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _error = l10n.commonInvalidNumber);
      return;
    }
    setState(() => _error = null);
    final label = _label.text.trim();
    final note = _note.text.trim();
    final nutrition = widget.controller.app.nutrition;
    final log = widget.log;
    final saved = await guardSave(
      context,
      () async {
        if (log == null) {
          await nutrition.addCaffeine(
            date: _date,
            time: _time,
            amountMg: amount,
            label: label.isEmpty ? null : label,
            note: note.isEmpty ? null : note,
          );
        } else {
          await nutrition.updateCaffeine(
            id: log.id,
            date: _date,
            time: _time,
            clearTime: _time == null,
            amountMg: amount,
            label: label.isEmpty ? null : label,
            clearLabel: label.isEmpty,
            note: note.isEmpty ? null : note,
            clearNote: note.isEmpty,
          );
        }
      },
      successMessage: l10n.nutritionCaffeineSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final log = widget.log;
    if (log == null) return;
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
      () => widget.controller.app.nutrition.deleteCaffeine(log.id),
      successMessage: l10n.nutritionCaffeineDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.log == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew ? l10n.nutritionCaffeineAdd : l10n.nutritionCaffeineEdit,
        ),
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
          Text(
            l10n.nutritionWaterQuick,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets.map((preset) {
              return ActionChip(
                label: Text('${preset.$1} · ${decimalInput(preset.$2)} mg'),
                onPressed: () {
                  setState(() {
                    _amount.text = decimalInput(preset.$2);
                    if (_label.text.trim().isEmpty) {
                      _label.text = preset.$1;
                    }
                    _error = null;
                  });
                },
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            autofocus: isNew,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.nutritionCaffeineAmount,
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _label,
            decoration: InputDecoration(
              labelText: l10n.nutritionCaffeineLabel,
              hintText: l10n.nutritionCaffeineLabelHint,
            ),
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
