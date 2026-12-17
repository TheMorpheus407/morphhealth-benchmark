import 'package:flutter/material.dart';

import '../../core/models/nutrition_goals.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';

class NutritionGoalsScreen extends StatefulWidget {
  const NutritionGoalsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<NutritionGoalsScreen> createState() => _NutritionGoalsScreenState();
}

class _NutritionGoalsScreenState extends State<NutritionGoalsScreen> {
  late final TextEditingController _waterCtrl;
  late final TextEditingController _kcalCtrl;
  late final TextEditingController _proteinCtrl;
  late final TextEditingController _carbsCtrl;
  late final TextEditingController _fatCtrl;

  @override
  void initState() {
    super.initState();
    final g = widget.controller.nutritionGoals;
    _waterCtrl = TextEditingController(text: g.waterMl?.toString() ?? '');
    _kcalCtrl =
        TextEditingController(text: g.caloriesKcal?.round().toString() ?? '');
    _proteinCtrl =
        TextEditingController(text: g.proteinG?.round().toString() ?? '');
    _carbsCtrl =
        TextEditingController(text: g.carbsG?.round().toString() ?? '');
    _fatCtrl = TextEditingController(text: g.fatG?.round().toString() ?? '');
  }

  @override
  void dispose() {
    _waterCtrl.dispose();
    _kcalCtrl.dispose();
    _proteinCtrl.dispose();
    _carbsCtrl.dispose();
    _fatCtrl.dispose();
    super.dispose();
  }

  double? _parsePosDouble(String raw) {
    final v = double.tryParse(raw.trim().replaceAll(',', '.'));
    return (v != null && v.isFinite && v > 0) ? v : null;
  }

  int? _parsePosInt(String raw) {
    final v = int.tryParse(raw.trim());
    return (v != null && v > 0) ? v : null;
  }

  Future<void> _save() async {
    final goals = NutritionGoals(
      waterMl: _parsePosInt(_waterCtrl.text),
      caloriesKcal: _parsePosDouble(_kcalCtrl.text),
      proteinG: _parsePosDouble(_proteinCtrl.text),
      carbsG: _parsePosDouble(_carbsCtrl.text),
      fatG: _parsePosDouble(_fatCtrl.text),
    );
    await widget.controller.updateNutritionGoals(goals);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dailyGoals),
        actions: [
          TextButton(
            onPressed: () {
              _waterCtrl.clear();
              _kcalCtrl.clear();
              _proteinCtrl.clear();
              _carbsCtrl.clear();
              _fatCtrl.clear();
            },
            child: Text(l10n.reset),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.dailyGoalsSubtitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 16),
          _GoalField(
            controller: _waterCtrl,
            label: '${l10n.water} (ml)',
            hint: '2000',
            icon: Icons.water_drop_outlined,
          ),
          const SizedBox(height: 12),
          _GoalField(
            controller: _kcalCtrl,
            label: l10n.t('Kalorien (kcal)', 'Calories (kcal)'),
            hint: '2000',
            icon: Icons.local_fire_department_outlined,
          ),
          const SizedBox(height: 12),
          _GoalField(
            controller: _proteinCtrl,
            label: 'Protein (g)',
            hint: '80',
            icon: Icons.egg_outlined,
          ),
          const SizedBox(height: 12),
          _GoalField(
            controller: _carbsCtrl,
            label: l10n.t('Kohlenhydrate (g)', 'Carbohydrates (g)'),
            hint: '230',
            icon: Icons.grain_outlined,
          ),
          const SizedBox(height: 12),
          _GoalField(
            controller: _fatCtrl,
            label: l10n.t('Fett (g)', 'Fat (g)'),
            hint: '65',
            icon: Icons.opacity_outlined,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: Text(l10n.save),
          ),
        ],
        ),
      ),
    );
  }
}

class _GoalField extends StatelessWidget {
  const _GoalField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear, size: 18),
          onPressed: controller.clear,
        ),
      ),
    );
  }
}
