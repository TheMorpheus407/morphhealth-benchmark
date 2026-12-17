import 'package:flutter/material.dart';

import '../../core/models/food_item.dart';
import '../../core/models/id_generator.dart';
import '../../core/models/nutrients.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../widgets/entry_dialogs.dart';

/// Full custom food editor supporting all 31 MorphHealth nutrients:
/// energy, 3 macros, 6 extended nutrients, 13 vitamins, and 8 minerals (P03).
class CustomFoodEditorScreen extends StatefulWidget {
  const CustomFoodEditorScreen({
    super.key,
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final FoodItem? existing;

  @override
  State<CustomFoodEditorScreen> createState() => _CustomFoodEditorScreenState();
}

class _CustomFoodEditorScreenState extends State<CustomFoodEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _brandCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _servingSizeCtrl;
  late final TextEditingController _servingLabelCtrl;
  late final Map<NutrientKey, TextEditingController> _nutrientCtrls;

  late BaseUnit _baseUnit;
  late BaseUnit _servingUnit;
  late bool _isFavorite;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final f = widget.existing;
    _nameCtrl = TextEditingController(text: f?.name ?? '');
    _brandCtrl = TextEditingController(text: f?.brand ?? '');
    _barcodeCtrl = TextEditingController(text: f?.barcode ?? '');
    _servingSizeCtrl = TextEditingController(
      text: f?.servingSize != null ? _rawNum(f!.servingSize!) : '',
    );
    _servingLabelCtrl = TextEditingController(text: f?.servingLabel ?? '');
    _baseUnit = f?.baseUnit ?? BaseUnit.g;
    _servingUnit = f?.servingUnit ?? _baseUnit;
    _isFavorite = f?.isFavorite ?? false;

    _nutrientCtrls = {
      for (final key in NutrientKey.values)
        key: TextEditingController(
          text: f?.nutrientsPer100.get(key) != null
              ? _rawNum(f!.nutrientsPer100.get(key)!)
              : '',
        ),
    };
  }

  String _rawNum(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _barcodeCtrl.dispose();
    _servingSizeCtrl.dispose();
    _servingLabelCtrl.dispose();
    for (final c in _nutrientCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() {
        _nameError = l10n.t(
          'Bitte gib einen Namen ein.',
          'Please enter a food name.',
        );
      });
      return;
    }

    final map = <NutrientKey, double>{};
    for (final key in NutrientKey.values) {
      final txt = _nutrientCtrls[key]!.text.trim().replaceAll(',', '.');
      if (txt.isEmpty) continue;
      final parsed = double.tryParse(txt);
      if (parsed != null && parsed.isFinite && parsed >= 0) {
        map[key] = parsed;
      }
    }

    final sSize = double.tryParse(
      _servingSizeCtrl.text.trim().replaceAll(',', '.'),
    );
    final nowIso = widget.controller.clock.nowIsoString();
    final existing = widget.existing;
    final food = FoodItem(
      id: existing?.id ?? IdGenerator.nextId('food'),
      name: name,
      brand: _brandCtrl.text.trim().isEmpty ? null : _brandCtrl.text.trim(),
      barcode:
          _barcodeCtrl.text.trim().isEmpty ? null : _barcodeCtrl.text.trim(),
      source: FoodSource.custom,
      baseUnit: _baseUnit,
      servingSize: sSize != null && sSize > 0 ? sSize : null,
      servingUnit: sSize != null && sSize > 0 ? _servingUnit : null,
      servingLabel: _servingLabelCtrl.text.trim().isEmpty
          ? null
          : _servingLabelCtrl.text.trim(),
      nutrientsPer100: NutrientProfile(map),
      isFavorite: _isFavorite,
      createdAt: existing?.createdAt.isNotEmpty == true
          ? existing!.createdAt
          : nowIso,
      updatedAt: nowIso,
    );

    await widget.controller.saveFood(food);
    if (mounted) Navigator.pop(context, food);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final perLabel =
        _baseUnit == BaseUnit.ml ? l10n.per100ml : l10n.per100g;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? l10n.createCustomFood
              : l10n.editCustomFood,
        ),
        actions: [
          if (widget.existing != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
              onPressed: () async {
                final ok = await EntryDialogs.confirmDelete(context);
                if (ok) {
                  await widget.controller.deleteFood(widget.existing!.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _isFavorite ? Colors.amber.shade700 : null,
            ),
            tooltip: l10n.favorites,
            onPressed: () => setState(() => _isFavorite = !_isFavorite),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: '${l10n.foodName} *',
                      errorText: _nameError,
                    ),
                    onChanged: (_) {
                      if (_nameError != null) setState(() => _nameError = null);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _brandCtrl,
                          decoration: InputDecoration(
                            labelText: '${l10n.brand} (${l10n.optional})',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _barcodeCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Barcode (${l10n.optional})',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Text(
                        l10n.baseReference,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      SegmentedButton<BaseUnit>(
                        segments: [
                          ButtonSegment(
                            value: BaseUnit.g,
                            label: Text(l10n.per100g),
                          ),
                          ButtonSegment(
                            value: BaseUnit.ml,
                            label: Text(l10n.per100ml),
                          ),
                        ],
                        selected: {_baseUnit},
                        onSelectionChanged: (sel) =>
                            setState(() => _baseUnit = sel.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _servingSizeCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: '${l10n.servingSize} (${l10n.optional})',
                            hintText: '50',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SegmentedButton<BaseUnit>(
                        segments: const [
                          ButtonSegment(value: BaseUnit.g, label: Text('g')),
                          ButtonSegment(value: BaseUnit.ml, label: Text('ml')),
                        ],
                        selected: {_servingUnit},
                        onSelectionChanged: (sel) =>
                            setState(() => _servingUnit = sel.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _servingLabelCtrl,
                    decoration: InputDecoration(
                      labelText: '${l10n.servingLabel} (${l10n.optional})',
                      hintText: l10n.t('z. B. 1 Scheibe (45 g)', 'e.g. 1 slice (45 g)'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _NutrientGroupEditorCard(
            title: '${l10n.nutrientGroupName(NutrientGroup.energyAndMacros)} ($perLabel)',
            keys: NutrientKey.byGroup(NutrientGroup.energyAndMacros),
            controllers: _nutrientCtrls,
            initiallyExpanded: true,
          ),
          const SizedBox(height: 12),
          _NutrientGroupEditorCard(
            title: '${l10n.nutrientGroupName(NutrientGroup.extended)} ($perLabel)',
            keys: NutrientKey.byGroup(NutrientGroup.extended),
            controllers: _nutrientCtrls,
            initiallyExpanded: true,
          ),
          const SizedBox(height: 12),
          _NutrientGroupEditorCard(
            title: '${l10n.nutrientGroupName(NutrientGroup.vitamins)} ($perLabel)',
            keys: NutrientKey.byGroup(NutrientGroup.vitamins),
            controllers: _nutrientCtrls,
            initiallyExpanded: false,
          ),
          const SizedBox(height: 12),
          _NutrientGroupEditorCard(
            title: '${l10n.nutrientGroupName(NutrientGroup.minerals)} ($perLabel)',
            keys: NutrientKey.byGroup(NutrientGroup.minerals),
            controllers: _nutrientCtrls,
            initiallyExpanded: false,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(l10n.save),
          ),
        ),
      ),
    );
  }
}

class _NutrientGroupEditorCard extends StatefulWidget {
  const _NutrientGroupEditorCard({
    required this.title,
    required this.keys,
    required this.controllers,
    required this.initiallyExpanded,
  });

  final String title;
  final List<NutrientKey> keys;
  final Map<NutrientKey, TextEditingController> controllers;
  final bool initiallyExpanded;

  @override
  State<_NutrientGroupEditorCard> createState() =>
      _NutrientGroupEditorCardState();
}

class _NutrientGroupEditorCardState extends State<_NutrientGroupEditorCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filledCount = widget.keys
        .where((k) => widget.controllers[k]!.text.trim().isNotEmpty)
        .length;

    return Card(
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  if (filledCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        '$filledCount/${widget.keys.length}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                    ),
                  Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (var i = 0; i < widget.keys.length; i += 2) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _NutrientField(
                            label:
                                '${l10n.nutrientName(widget.keys[i])} (${widget.keys[i].unit})',
                            controller: widget.controllers[widget.keys[i]]!,
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (i + 1 < widget.keys.length)
                          Expanded(
                            child: _NutrientField(
                              label:
                                  '${l10n.nutrientName(widget.keys[i + 1])} (${widget.keys[i + 1].unit})',
                              controller:
                                  widget.controllers[widget.keys[i + 1]]!,
                            ),
                          )
                        else
                          const Expanded(child: SizedBox.shrink()),
                      ],
                    ),
                    if (i + 2 < widget.keys.length) const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NutrientField extends StatelessWidget {
  const _NutrientField({required this.label, required this.controller});

  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
    );
  }
}
