import 'package:flutter/material.dart';

import '../../core/models/food_item.dart';
import '../../core/models/id_generator.dart';
import '../../core/models/local_date.dart';
import '../../core/models/meal_entry.dart';
import '../../core/models/nutrients.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../widgets/entry_dialogs.dart';
import '../widgets/nutrient_breakdown_card.dart';
import 'custom_food_editor_screen.dart';

/// Displays a food item's full nutrient profile and allows logging a new
/// [MealEntry] or editing an existing [MealEntry] in `g`, `ml`, or `serving`.
class FoodDetailLogScreen extends StatefulWidget {
  const FoodDetailLogScreen({
    super.key,
    required this.controller,
    required this.food,
    this.existingEntry,
    this.initialDate,
    this.initialMealType,
  });

  final AppController controller;
  final FoodItem food;
  final MealEntry? existingEntry;
  final LocalDate? initialDate;
  final MealType? initialMealType;

  @override
  State<FoodDetailLogScreen> createState() => _FoodDetailLogScreenState();
}

class _FoodDetailLogScreenState extends State<FoodDetailLogScreen> {
  late FoodItem _food;
  late TextEditingController _amountCtrl;
  late TextEditingController _noteCtrl;
  late AmountUnit _unit;
  late MealType _mealType;
  late LocalDate _date;
  late TimeOfDay _time;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    _food = widget.controller.repository.getFoodById(widget.food.id) ??
        widget.food;
    final entry = widget.existingEntry;
    if (entry != null) {
      _unit = entry.unit;
      _amountCtrl = TextEditingController(
        text: entry.amount == entry.amount.roundToDouble()
            ? entry.amount.round().toString()
            : entry.amount.toString(),
      );
      _noteCtrl = TextEditingController(text: entry.note ?? '');
      _mealType = entry.mealType;
      _date = entry.localDate;
      final parsedTs = DateTime.tryParse(entry.timestamp)?.toLocal();
      final now = widget.controller.clock.now();
      _time = parsedTs != null
          ? TimeOfDay(hour: parsedTs.hour, minute: parsedTs.minute)
          : TimeOfDay(hour: now.hour, minute: now.minute);
    } else {
      _unit = _food.baseUnit == BaseUnit.ml ? AmountUnit.ml : AmountUnit.g;
      final defaultAmt = _food.servingSize ?? 100.0;
      _amountCtrl = TextEditingController(
        text: defaultAmt == defaultAmt.roundToDouble()
            ? defaultAmt.round().toString()
            : defaultAmt.toString(),
      );
      _noteCtrl = TextEditingController();
      _mealType = widget.initialMealType ?? _defaultMealType();
      _date = widget.initialDate ?? widget.controller.selectedDate;
      final now = widget.controller.clock.now();
      _time = TimeOfDay(hour: now.hour, minute: now.minute);
    }
  }

  MealType _defaultMealType() {
    final h = widget.controller.clock.now().hour;
    if (h < 11) return MealType.breakfast;
    if (h < 15) return MealType.lunch;
    if (h < 21) return MealType.dinner;
    return MealType.snack;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  double get _parsedAmount {
    final v = double.tryParse(_amountCtrl.text.trim().replaceAll(',', '.'));
    return (v != null && v.isFinite && v > 0) ? v : 0;
  }

  NutrientProfile get _previewNutrients =>
      _food.computeNutrients(_parsedAmount, _unit);

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final amount = _parsedAmount;
    if (amount <= 0) {
      setState(() {
        _amountError = l10n.t(
          'Bitte eine positive Menge eingeben.',
          'Please enter a positive amount.',
        );
      });
      return;
    }

    final ts = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    ).toUtc().toIso8601String();
    final note = _noteCtrl.text.trim();
    final existing = widget.existingEntry;

    final entry = existing != null
        ? existing.copyWith(
            amount: amount,
            unit: _unit,
            mealType: _mealType,
            localDate: _date,
            timestamp: ts,
            note: note.isEmpty ? null : note,
            clearNote: note.isEmpty,
          )
        : MealEntry.fromFood(
            id: IdGenerator.nextId('meal'),
            food: _food,
            amount: amount,
            unit: _unit,
            mealType: _mealType,
            localDate: _date,
            timestamp: ts,
            note: note.isEmpty ? null : note,
          );

    await widget.controller.saveMeal(entry);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final savedFood = widget.controller.repository.getFoodById(_food.id);
    final isFav = savedFood?.isFavorite ?? _food.isFavorite;
    final preview = _previewNutrients;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existingEntry != null ? l10n.edit : l10n.addFood,
        ),
        actions: [
          if (_food.source == FoodSource.custom && widget.existingEntry == null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: l10n.editCustomFood,
              onPressed: () async {
                final updated = await Navigator.push<FoodItem>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomFoodEditorScreen(
                      controller: widget.controller,
                      existing: _food,
                    ),
                  ),
                );
                if (updated != null && mounted) {
                  setState(() => _food = updated);
                }
              },
            ),
          IconButton(
            icon: Icon(
              isFav ? Icons.star_rounded : Icons.star_outline_rounded,
              color: isFav ? Colors.amber.shade700 : null,
            ),
            tooltip: l10n.favorites,
            onPressed: () async {
              await widget.controller.toggleFavoriteFood(_food);
              if (mounted) {
                setState(() {
                  _food = widget.controller.repository.getFoodById(_food.id) ??
                      _food;
                });
              }
            },
          ),
          if (widget.existingEntry != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.delete,
              onPressed: () async {
                final ok = await EntryDialogs.confirmDelete(context);
                if (ok) {
                  await widget.controller.deleteMeal(widget.existingEntry!.id);
                  if (context.mounted) Navigator.pop(context, true);
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _food.displayNameForLocale(l10n.languageCode),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  if (_food.brand != null || _food.barcode != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (_food.brand != null) _food.brand!,
                        if (_food.barcode != null) '#${_food.barcode}',
                      ].join(' · '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                  if (_food.servingLabel != null || _food.servingSize != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${l10n.servingSize}: ${_food.servingLabel ?? '${l10n.formatNumber(_food.effectiveServingSize, decimals: 1)} ${_food.effectiveServingUnit.jsonValue}'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _amountCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: l10n.amount,
                            errorText: _amountError,
                          ),
                          onChanged: (_) => setState(() => _amountError = null),
                        ),
                      ),
                      const SizedBox(width: 10),
                      DropdownMenu<AmountUnit>(
                        initialSelection: _unit,
                        label: Text(l10n.unit),
                        dropdownMenuEntries: [
                          for (final u in AmountUnit.values)
                            DropdownMenuEntry(
                              value: u,
                              label: l10n.amountUnitName(u),
                            ),
                        ],
                        onSelected: (u) {
                          if (u == null) return;
                          setState(() {
                            if (u == AmountUnit.serving && _unit != AmountUnit.serving) {
                              _amountCtrl.text = '1';
                            } else if (_unit == AmountUnit.serving &&
                                u != AmountUnit.serving) {
                              _amountCtrl.text = '100';
                            }
                            _unit = u;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.meal,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final mt in MealType.values)
                        ChoiceChip(
                          label: Text(l10n.mealTypeName(mt)),
                          selected: _mealType == mt,
                          onSelected: (_) => setState(() => _mealType = mt),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _date.toLocalDateTime(),
                              firstDate: DateTime(1990),
                              lastDate: DateTime(_date.year + 2, 12, 31),
                            );
                            if (picked != null) {
                              setState(() => _date = LocalDate.fromDateTime(picked));
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: Text(l10n.formatDate(_date)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _time,
                          );
                          if (picked != null) {
                            setState(() => _time = picked);
                          }
                        },
                        icon: const Icon(Icons.schedule, size: 16),
                        label: Text(
                          '${_time.hour.toString().padLeft(2, '0')}:'
                          '${_time.minute.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _noteCtrl,
                    decoration: InputDecoration(
                      labelText: '${l10n.note} (${l10n.optional})',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _MacroPill(
                    label: l10n.nutrientName(NutrientKey.caloriesKcal),
                    value: '${l10n.formatNumber(preview.caloriesKcal, decimals: 0)} kcal',
                  ),
                  _MacroPill(
                    label: l10n.nutrientName(NutrientKey.proteinG),
                    value: '${l10n.formatNumber(preview.proteinG)} g',
                  ),
                  _MacroPill(
                    label: l10n.nutrientName(NutrientKey.carbsG),
                    value: '${l10n.formatNumber(preview.carbsG)} g',
                  ),
                  _MacroPill(
                    label: l10n.nutrientName(NutrientKey.fatG),
                    value: '${l10n.formatNumber(preview.fatG)} g',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          NutrientBreakdownCard(
            profile: preview,
            title: l10n.t(
              'Nährwerte für gewählte Menge (31)',
              'Nutrients for chosen amount (31)',
            ),
            initiallyExpanded: true,
          ),
          const SizedBox(height: 12),
          NutrientBreakdownCard(
            profile: _food.nutrientsPer100,
            title: l10n.t(
              'Nährwerte pro 100 ${_food.baseUnit.jsonValue}',
              'Nutrients per 100 ${_food.baseUnit.jsonValue}',
            ),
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

class _MacroPill extends StatelessWidget {
  const _MacroPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
