import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../widgets/common.dart';

/// Freiwillige Tagesziele für Wasser, Kalorien und die Makronährstoffe.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late final Map<String, TextEditingController> _fields;
  String? _error;

  static const List<String> _keys = <String>[
    'water',
    'energy',
    'protein',
    'carbohydrates',
    'fat',
  ];

  @override
  void initState() {
    super.initState();
    final goals = widget.controller.settings.goals;
    String text(double? value) => value == null ? '' : decimalInput(value);
    _fields = <String, TextEditingController>{
      'water': TextEditingController(text: text(goals.waterMl)),
      'energy': TextEditingController(text: text(goals.energyKcal)),
      'protein': TextEditingController(text: text(goals.proteinG)),
      'carbohydrates': TextEditingController(text: text(goals.carbohydratesG)),
      'fat': TextEditingController(text: text(goals.fatG)),
    };
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final values = <String, double?>{};
    for (final key in _keys) {
      final text = _fields[key]!.text.trim();
      if (text.isEmpty) {
        values[key] = null;
        continue;
      }
      final parsed = parseDecimal(text);
      if (parsed == null || parsed <= 0) {
        setState(() => _error = l10n.goalsInvalid);
        return;
      }
      values[key] = parsed;
    }
    setState(() => _error = null);
    final saved = await guardSave(
      context,
      () => widget.controller.updateSettings(
        (current) => current.copyWith(
          goals: Goals(
            waterMl: values['water'],
            energyKcal: values['energy'],
            proteinG: values['protein'],
            carbohydratesG: values['carbohydrates'],
            fatG: values['fat'],
          ),
        ),
      ),
      successMessage: l10n.goalsSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final labels = <String, String>{
      'water': l10n.goalsWater,
      'energy': l10n.goalsEnergy,
      'protein': l10n.goalsProtein,
      'carbohydrates': l10n.goalsCarbohydrates,
      'fat': l10n.goalsFat,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Text(
            l10n.goalsHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final key in _keys)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: TextField(
                controller: _fields[key],
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: labels[key],
                  suffixIcon: IconButton(
                    tooltip: l10n.goalsClear,
                    icon: const Icon(Icons.clear),
                    onPressed: () => _fields[key]!.clear(),
                  ),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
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
