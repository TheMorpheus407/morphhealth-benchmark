import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import '../shared/models.dart';
import 'food_picker_screen.dart';
import 'package:uuid/uuid.dart';

/// Erfassen/Bearbeiten eines Verzehreintags.
class NutritionAddScreen extends StatefulWidget {
  final String date;
  final NutritionEntry? entry; // null = neu
  final bool isEdit;

  const NutritionAddScreen({super.key, required this.date, this.entry, required this.isEdit});

  @override
  State<NutritionAddScreen> createState() => _NutritionAddScreenState();
}

class _NutritionAddScreenState extends State<NutritionAddScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  QuantityUnit _unit = QuantityUnit.grams;
  Meal _meal = Meal.breakfast;
  late String _date;
  late String _time;
  PickedFood? _picked;

  @override
  void initState() {
    super.initState();
    _date = widget.entry?.when.date ?? widget.date;
    _time = widget.entry?.when.time ?? nowTime();
    _meal = widget.entry?.meal ?? Meal.breakfast;
    _unit = widget.entry?.unit ?? QuantityUnit.grams;
    _quantityController.text = widget.entry?.quantity.toStringAsFixed(widget.entry!.quantity == widget.entry!.quantity.roundToDouble() ? 0 : 1) ?? '150';
    final entry = widget.entry;
    if (entry != null) {
      _picked = PickedFood(
        name: entry.foodName,
        brand: entry.foodBrand,
        barcode: entry.foodBarcode,
        per100g: entry.per100g,
        portionSize: entry.portionSize,
        portionUnit: entry.portionUnit,
        isCustom: entry.foodId.startsWith('custom:'),
        isFavorite: false,
        customId: entry.foodId.startsWith('custom:') ? entry.foodId.substring('custom:'.length) : null,
      );
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    super.dispose();
  }

  Future<void> _pickFood() async {
    final picked = await pushScreen<PickedFood>(context, const FoodPickerScreen());
    if (!mounted) return;
    if (picked != null) {
      setState(() => _picked = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (_picked == null) {
      showSnack(context, context.l10n.t('validation.name'));
      return;
    }
    final quantity = double.tryParse(_quantityController.text.trim().replaceAll(',', '.')) ?? 0;
    if (quantity <= 0) {
      _quantityController.text = '0';
      return;
    }
    final entry = NutritionEntry(
      id: widget.entry?.id ?? const Uuid().v4(),
      foodId: _picked!.customId != null ? 'custom:${_picked!.customId}' : (_picked!.barcode != null ? 'off:${_picked!.barcode}' : 'custom:${_picked!.customId ?? const Uuid().v4()}'),
      foodName: _picked!.name,
      foodBrand: _picked!.brand,
      foodBarcode: _picked!.barcode,
      unit: _unit,
      quantity: quantity,
      meal: _meal,
      when: LocalDateTime(_date, _time),
      per100g: _picked!.per100g,
      portionSize: _picked!.portionSize,
      portionUnit: _picked!.portionUnit,
      createdAt: widget.entry?.createdAt ?? todayString(),
    );
    context.store.setNutritionEntry(entry).then((_) {
      if (!mounted) return;
      showSnack(context, context.l10n.t(widget.isEdit ? 'toast.entryUpdated' : 'toast.entrySaved'));
      Navigator.pop(context);
    });
  }

  Future<void> _pickDate() async {
    final current = DateTime.parse(_date);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _date = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _pickTime() async {
    final parts = _time.split(':');
    final h = int.tryParse(parts[0]) ?? 12;
    final m = int.tryParse(parts[1]) ?? 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: h, minute: m),
    );
    if (picked != null) {
      setState(() {
        _time = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdit ? l10n.t('nutrition.edit') : l10n.t('nutrition.addFood')),
        actions: [
          TextButton(onPressed: _save, child: Text(l10n.t('common.save'))),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Lebensmittelauswahl
            GestureDetector(
              onTap: _pickFood,
              child: Card(
                elevation: 0,
                color: _picked == null ? Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4) : null,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(_picked == null ? Icons.search_outlined : Icons.restaurant_outlined, size: 32, color: _picked == null ? Theme.of(context).colorScheme.onSurfaceVariant : Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _picked == null
                            ? Text(l10n.t('nutrition.foodPicker.title'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_picked!.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      _picked!.brand,
                                      _picked!.per100g['energyKcal'] != null
                                          ? '${_picked!.per100g['energyKcal']!.toStringAsFixed(0)} kcal/100 g'
                                          : l10n.t('nutrition.food.noNutritions'),
                                      if (_picked!.portionSize != null) '1 ${l10n.t('nutrition.foodDetails.servings')} ≈ ${_picked!.portionSize!.toStringAsFixed(0)} ${_picked!.portionUnit ?? 'g'}',
                                    ].whereType<String>().join(' · '),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(width: 8),
                      Icon(Icons.chevron_right, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Menge
            Text(l10n.t('validation.quantity'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _quantityController,
                    decoration: InputDecoration(
                      border: const OutlineInputBorder(),
                      suffixText: _unitSuffix(),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      final n = double.tryParse(v?.trim().replaceAll(',', '.') ?? '');
                      if (n == null || n <= 0) return l10n.t('validation.quantity');
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<QuantityUnit>(
                  value: _unit,
                  underline: const SizedBox(),
                  items: [
                    DropdownMenuItem(value: QuantityUnit.grams, child: Text('g')),
                    DropdownMenuItem(value: QuantityUnit.milliliters, child: Text('ml')),
                    DropdownMenuItem(value: QuantityUnit.portions, child: Text(l10n.t('nutrition.foodDetails.servings'))),
                  ],
                  onChanged: (v) => setState(() => _unit = v ?? QuantityUnit.grams),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Mahlzeit
            Text(l10n.t('nutrition.meals.title'), style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            DropdownButtonFormField<Meal>(
              initialValue: _meal,
              items: [
                DropdownMenuItem(value: Meal.breakfast, child: Text(l10n.t('nutrition.meals.breakfast'))),
                DropdownMenuItem(value: Meal.lunch, child: Text(l10n.t('nutrition.meals.lunch'))),
                DropdownMenuItem(value: Meal.dinner, child: Text(l10n.t('nutrition.meals.dinner'))),
                DropdownMenuItem(value: Meal.snack, child: Text(l10n.t('nutrition.meals.snack'))),
              ],
              onChanged: (v) => setState(() => _meal = v ?? Meal.breakfast),
              decoration: InputDecoration(border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 16),

            // Datum + Uhrzeit
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _pickDate,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.t('common.date'),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                      ),
                      child: Text(_date),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _pickTime,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.t('common.time'),
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.access_time, size: 18),
                      ),
                      child: Text(_time),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check),
              label: Text(l10n.t('common.save')),
            ),
          ],
        ),
      ),
    );
  }

  String _unitSuffix() {
    return switch (_unit) {
      QuantityUnit.grams => 'g',
      QuantityUnit.milliliters => 'ml',
      QuantityUnit.portions => 'Portion',
    };
  }
}
