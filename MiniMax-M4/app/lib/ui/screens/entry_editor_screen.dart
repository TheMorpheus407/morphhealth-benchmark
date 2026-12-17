import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';
import '../widgets/nutrient_views.dart';
import 'food_search_screen.dart';

/// Verzehreintrag erfassen oder bearbeiten.
class EntryEditorScreen extends StatefulWidget {
  const EntryEditorScreen({
    super.key,
    required this.controller,
    required this.date,
    this.meal,
    this.food,
    this.entry,
  });

  final AppController controller;
  final LocalDate date;
  final MealType? meal;
  final FoodItem? food;
  final DiaryEntry? entry;

  @override
  State<EntryEditorScreen> createState() => _EntryEditorScreenState();
}

class _EntryEditorScreenState extends State<EntryEditorScreen> {
  late final TextEditingController _quantity;
  late final TextEditingController _note;
  FoodItem? _food;
  late QuantityUnit _unit;
  late MealType _meal;
  late LocalDate _date;
  String? _time;
  String? _error;
  bool _foodChanged = false;

  bool get _isEdit => widget.entry != null;

  @override
  void initState() {
    super.initState();
    final entry = widget.entry;
    _food = widget.food ??
        (entry == null ? null : widget.controller.app.nutrition.foodById(entry.foodId));
    _unit = entry?.unit ?? _defaultUnit(_food);
    _meal = entry?.meal ?? widget.meal ?? _defaultMeal();
    _date = entry?.date ?? widget.date;
    _time = entry?.time;
    _quantity = TextEditingController(
      text: entry == null ? _defaultQuantity(_unit) : decimalInput(entry.quantity),
    );
    _note = TextEditingController(text: entry?.note ?? '');
  }

  static QuantityUnit _defaultUnit(FoodItem? food) {
    if (food == null) return QuantityUnit.g;
    if (food.per100g != null && food.per100g!.isNotEmpty) return QuantityUnit.g;
    if (food.per100ml != null && food.per100ml!.isNotEmpty) return QuantityUnit.ml;
    if (food.perPortion != null && food.perPortion!.isNotEmpty) {
      return QuantityUnit.portion;
    }
    return QuantityUnit.g;
  }

  static String _defaultQuantity(QuantityUnit unit) =>
      unit == QuantityUnit.portion ? '1' : '100';

  MealType _defaultMeal() {
    final hour = widget.controller.app.clock.now().hour;
    if (hour < 11) return MealType.breakfast;
    if (hour < 15) return MealType.lunch;
    if (hour < 21) return MealType.dinner;
    return MealType.snack;
  }

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    super.dispose();
  }

  EntryNutrients? get _preview {
    final food = _food;
    final quantity = parseDecimal(_quantity.text);
    if (food == null || quantity == null || quantity <= 0) return null;
    return computeEntryNutrients(food: food, quantity: quantity, unit: _unit);
  }

  Future<void> _changeFood() async {
    final selected = await Navigator.of(context).push<FoodItem>(
      MaterialPageRoute<FoodItem>(
        builder: (_) => FoodSearchScreen(
          controller: widget.controller,
          date: _date,
          meal: _meal,
          pickOnly: true,
        ),
      ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _food = selected;
      _foodChanged = true;
      _error = null;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final food = _food;
    final quantity = parseDecimal(_quantity.text);
    if (food == null) {
      setState(() => _error = l10n.entryNoFood);
      return;
    }
    if (quantity == null || quantity <= 0) {
      setState(() => _error = l10n.entryQuantityInvalid);
      return;
    }
    setState(() => _error = null);
    final note = _note.text.trim();
    final service = widget.controller.app.nutrition;
    final entry = widget.entry;
    final saved = await guardSave(
      context,
      () async {
        if (entry == null) {
          await service.addEntry(
            food: food,
            quantity: quantity,
            unit: _unit,
            meal: _meal,
            date: _date,
            time: _time,
            note: note.isEmpty ? null : note,
          );
        } else {
          await service.updateEntry(
            id: entry.id,
            food: _foodChanged ? food : null,
            quantity: quantity,
            unit: _unit,
            meal: _meal,
            date: _date,
            time: _time,
            clearTime: _time == null,
            note: note.isEmpty ? null : note,
            clearNote: note.isEmpty,
          );
        }
      },
      successMessage: l10n.entrySaved,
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
      () => widget.controller.app.nutrition.deleteEntry(entry.id),
      successMessage: l10n.entryDeleted,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final food = _food;
    final preview = _preview;
    final quickAmounts = _unit == QuantityUnit.portion
        ? const <double>[0.5, 1, 1.5, 2, 3]
        : const <double>[50, 100, 150, 200, 250];
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.entryTitleEdit : l10n.entryTitleNew),
        actions: <Widget>[
          if (_isEdit)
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
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    food?.displayTitle ?? l10n.entryNoFood,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (food != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        (food.isCustom
                                ? l10n.foodSourceCustom
                                : l10n.foodSourceOff) +
                            (food.portionLabel == null
                                ? ''
                                : ' · ${food.portionLabel!}'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    icon: const Icon(Icons.swap_horiz),
                    label: Text(l10n.entryFoodChange),
                    onPressed: _changeFood,
                  ),
                ],
              ),
            ),
          ),
          if (_isEdit && food == null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.nutritionEntryMissingFood,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _quantity,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.entryQuantity,
              suffixText: Labels.quantityUnit(l10n, _unit),
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickAmounts.map((amount) {
              return ActionChip(
                label: Text(
                  '${decimalInput(amount)} ${Labels.quantityUnit(l10n, _unit)}',
                ),
                onPressed: () {
                  setState(() {
                    _quantity.text = decimalInput(amount);
                    _error = null;
                  });
                },
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 12),
          SegmentedButton<QuantityUnit>(
            segments: QuantityUnit.values
                .map(
                  (unit) => ButtonSegment<QuantityUnit>(
                    value: unit,
                    label: Text(Labels.quantityUnit(l10n, unit)),
                  ),
                )
                .toList(growable: false),
            selected: <QuantityUnit>{_unit},
            onSelectionChanged: (selection) {
              setState(() {
                _unit = selection.first;
                _error = null;
              });
            },
          ),
          if (_unit == QuantityUnit.portion &&
              food != null &&
              (food.portionGrams != null || food.portionMilliliters != null))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.entryPortionInfo(
                  decimalInput(food.portionGrams ?? food.portionMilliliters!),
                  food.portionGrams != null
                      ? l10n.commonUnitGram
                      : l10n.commonUnitMilliliter,
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            l10n.entryMeal,
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: MealType.ordered.map((meal) {
              return ChoiceChip(
                label: Text(Labels.meal(l10n, meal)),
                selected: _meal == meal,
                onSelected: (_) => setState(() => _meal = meal),
              );
            }).toList(growable: false),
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
          SectionCard(
            title: l10n.entryPreview,
            subtitle: preview == null
                ? null
                : (preview.approximate
                    ? l10n.nutritionEntryApproximate
                    : null),
            child: preview == null || preview.isEmpty
                ? Text(
                    preview == null
                        ? l10n.entryQuantityInvalid
                        : l10n.entryUnitNotAvailable(
                            Labels.quantityUnit(l10n, _unit),
                          ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      NutrientSummaryGrid(values: preview.values),
                      const SizedBox(height: 8),
                      NutrientGroupList(
                        values: preview.values,
                        groups: const <NutrientGroup>[
                          NutrientGroup.details,
                          NutrientGroup.vitamins,
                          NutrientGroup.minerals,
                        ],
                      ),
                    ],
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
