import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import 'shared.dart';
import '../shared/models.dart';
import '../shared/nutrition.dart';
import 'package:uuid/uuid.dart';

/// Legt ein neues eigenes Lebensmittel an oder bearbeitet eines.
class CustomFoodScreen extends StatefulWidget {
  final CustomFood? food;

  const CustomFoodScreen({super.key, this.food});

  @override
  State<CustomFoodScreen> createState() => _CustomFoodScreenState();
}

class _CustomFoodScreenState extends State<CustomFoodScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.food?.name ?? '');
  late final _portionSizeController = TextEditingController(text: widget.food?.portionSize?.toStringAsFixed(0) ?? '');
  late String _portionUnit = widget.food?.portionUnit ?? 'g';
  late final Map<String, TextEditingController> _valueControllers =
      <String, TextEditingController>{};

  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _editing = widget.food != null;
    final per100g = widget.food?.per100g;
    for (final n in Nutrients.all) {
      _valueControllers[n.key] = TextEditingController(
        text: per100g?[n.key] != null ? _displayRaw(n, per100g![n.key]!) : '',
      );
    }
  }

  String _displayRaw(Nutrient nutrient, double grams) {
    final v = nutrient.displayValue(grams);
    if (v.abs() >= 100) return v.toStringAsFixed(0);
    if (v.abs() >= 10) return v.toStringAsFixed(1);
    return v.toStringAsFixed(2);
  }

  double? _parseValue(Nutrient nutrient, String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    final v = double.tryParse(text);
    if (v == null) return null;
    return v / nutrient.factor; // g pro 100g
  }

  @override
  void dispose() {
    _nameController.dispose();
    _portionSizeController.dispose();
    for (final c in _valueControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final portionSize = _portionSizeController.text.trim().isEmpty ? null : double.tryParse(_portionSizeController.text.trim().replaceAll(',', '.'));
    if (portionSize != null && portionSize <= 0) {
      // Validierung erzwingt > 0
      return;
    }

    final per100g = <String, double?>{};
    for (final n in Nutrients.all) {
      per100g[n.key] = _parseValue(n, _valueControllers[n.key]!.text);
    }

    final food = CustomFood(
      id: widget.food?.id ?? const Uuid().v4(),
      name: name,
      sourceKind: 'custom',
      portionSize: portionSize,
      portionUnit: portionSize == null ? null : _portionUnit,
      per100g: NutrientValues(per100g),
      favorite: widget.food?.favorite ?? false,
      createdAt: widget.food?.createdAt ?? todayString(),
    );

    context.store.setCustomFood(food).then((_) {
      if (!mounted) return;
      showSnack(context, _editing ? context.l10n.t('toast.customUpdated') : context.l10n.t('toast.customAdded'));
      Navigator.pop(context, food);
    });
  }

  String todayString() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.t('nutrition.custom.edit') : l10n.t('nutrition.custom.new')),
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
              decoration: InputDecoration(
                labelText: l10n.t('common.name'),
                border: const OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (v) => (v == null || v.trim().isEmpty) ? l10n.t('validation.custom.name') : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _portionSizeController,
                    decoration: InputDecoration(
                      labelText: l10n.t('nutrition.custom.portionSize'),
                      border: const OutlineInputBorder(),
                      helperText: l10n.t('nutrition.custom.portionSizeHint'),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = double.tryParse(v.trim().replaceAll(',', '.'));
                      if (n == null || n <= 0) return l10n.t('validation.custom.portion');
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _portionUnit,
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'g', child: Text('g')),
                    DropdownMenuItem(value: 'ml', child: Text('ml')),
                  ],
                  onChanged: (v) => setState(() => _portionUnit = v ?? 'g'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(l10n.t('nutrition.custom.basis'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            _section(context, l10n.t('nutrition.macros.title'), Nutrients.macros),
            const SizedBox(height: 12),
            _section(context, l10n.t('nutrition.micros.title'), [...Nutrients.vitamins, ...Nutrients.minerals]),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<Nutrient> nutrients) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
        ),
        ...nutrients.map((n) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(_nutrientLabel(context, n.key), style: const TextStyle(fontWeight: FontWeight.w500)),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextFormField(
                      controller: _valueControllers[n.key],
                      decoration: InputDecoration(
                        suffixText: n.displayUnit,
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: false),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final n2 = double.tryParse(v.trim().replaceAll(',', '.'));
                        if (n2 == null || n2 < 0) return 'ungültig';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  String _nutrientLabel(BuildContext context, String key) => _nutrientLabelDe(context, key);
}

String _nutrientLabelDe(BuildContext context, String key) {
  switch (key) {
    case 'energyKcal':
      return 'Kalorien';
    case 'protein':
      return 'Protein';
    case 'carbs':
      return 'Kohlenhydrate';
    case 'fat':
      return 'Fett';
    case 'satFat':
      return 'gesättigte Fettsäuren';
    case 'sugars':
      return 'Zucker';
    case 'fiber':
      return 'Ballaststoffe';
    case 'salt':
      return 'Salz';
    case 'sodium':
      return 'Natrium';
    case 'caffeine':
      return 'Koffein';
    case 'vitaminA':
      return 'Vitamin A';
    case 'vitaminC':
      return 'Vitamin C';
    case 'vitaminD':
      return 'Vitamin D';
    case 'vitaminE':
      return 'Vitamin E';
    case 'vitaminK':
      return 'Vitamin K';
    case 'b1':
      return 'B1 (Thiamin)';
    case 'b2':
      return 'B2 (Riboflavin)';
    case 'b3':
      return 'B3 (Niacin)';
    case 'b5':
      return 'B5 (Pantothensäure)';
    case 'b6':
      return 'B6 (Pyridoxin)';
    case 'b7':
      return 'B7 (Biotin)';
    case 'b9':
      return 'B9 (Folat)';
    case 'b12':
      return 'B12';
    case 'calcium':
      return 'Kalzium';
    case 'iron':
      return 'Eisen';
    case 'magnesium':
      return 'Magnesium';
    case 'potassium':
      return 'Kalium';
    case 'zinc':
      return 'Zink';
    case 'selenium':
      return 'Selen';
    case 'iodine':
      return 'Iod';
    case 'phosphorus':
      return 'Phosphor';
    default:
      return key;
  }
}
