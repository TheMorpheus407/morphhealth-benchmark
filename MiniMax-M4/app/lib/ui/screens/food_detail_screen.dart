import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../widgets/common.dart';
import '../widgets/nutrient_views.dart';
import 'entry_editor_screen.dart';
import 'food_editor_screen.dart';

/// Detailansicht eines Lebensmittels mit allen Nährwerten.
class FoodDetailScreen extends StatelessWidget {
  const FoodDetailScreen({
    super.key,
    required this.controller,
    required this.foodId,
    this.date,
    this.meal,
  });

  final AppController controller;
  final String foodId;
  final LocalDate? date;
  final MealType? meal;

  Future<void> _delete(BuildContext context, FoodItem food) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.foodDeleteConfirmTitle,
      message: l10n.foodDeleteConfirmMessage,
      confirmLabel: l10n.commonDelete,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final saved = await guardSave(
      context,
      () => controller.app.nutrition.deleteFood(food.id),
      successMessage: l10n.foodDeleted,
    );
    if (saved && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _toggleFavorite(BuildContext context, FoodItem food) async {
    try {
      await controller.app.nutrition.setFavorite(food.id, !food.isFavorite);
    } catch (error) {
      if (context.mounted) {
        await showErrorDialog(context, error);
      }
    }
  }

  int _usageCount(FoodItem food) {
    return controller.app.store
        .ofKind<DiaryEntry>(RecordKind.diary)
        .where((entry) => entry.foodId == food.id)
        .length;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final food = controller.app.nutrition.foodById(foodId);
    if (food == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.foodDetailTitle)),
        body: Center(child: Text(l10n.errorNotFound)),
      );
    }
    final locale = Localizations.localeOf(context).languageCode;
    final usage = _usageCount(food);
    final entries = <Widget>[
      SectionCard(
        title: food.nameFor(locale),
        subtitle: <String>[
          if (food.brand != null && food.brand!.isNotEmpty) food.brand!,
          food.isCustom ? l10n.foodSourceCustom : l10n.foodSourceOff,
          if (food.barcode != null) '${l10n.foodBarcode} ${food.barcode!}',
        ].join(' · '),
        trailing: IconButton(
          tooltip: food.isFavorite
              ? l10n.foodFavoriteRemove
              : l10n.foodFavoriteAdd,
          icon: Icon(food.isFavorite ? Icons.star : Icons.star_border),
          onPressed: () => _toggleFavorite(context, food),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (food.portionLabel != null ||
                food.portionGrams != null ||
                food.portionMilliliters != null)
              KeyValueRow(
                label: l10n.foodPortion,
                value: <String>[
                  if (food.portionLabel != null) food.portionLabel!,
                  if (food.portionGrams != null)
                    '${food.portionGrams!.toStringAsFixed(0)} g',
                  if (food.portionMilliliters != null)
                    '${food.portionMilliliters!.toStringAsFixed(0)} ml',
                ].join(' · '),
              ),
            if (usage > 0)
              KeyValueRow(
                label: l10n.nutritionNutrients,
                value: l10n.foodUsedInEntries(usage),
              ),
            if (food.note != null)
              KeyValueRow(label: l10n.commonNote, value: food.note!),
            if (!food.isCustom)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.foodNoteOffReadonly,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    ];

    void addBasis(String title, NutrientMap? values) {
      if (values == null || values.isEmpty) return;
      entries.add(
        const SizedBox(height: 12),
      );
      entries.add(
        SectionCard(
          title: title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              NutrientSummaryGrid(values: values),
              const SizedBox(height: 8),
              NutrientGroupList(values: values),
            ],
          ),
        ),
      );
    }

    addBasis(l10n.foodNutrientValues(l10n.commonPer100g), food.per100g);
    addBasis(l10n.foodNutrientValues(l10n.commonPer100ml), food.per100ml);
    addBasis(l10n.foodNutrientValues(l10n.commonPerPortion), food.perPortion);

    if (!food.hasNutrientData) {
      entries.add(
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: EmptyHint(text: l10n.foodNoNutrientData),
        ),
      );
    }

    if (food.valueNotes.isNotEmpty) {
      entries.add(
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: SectionCard(
            title: l10n.foodValueNotes,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: food.valueNotes
                  .map(
                    (code) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${Labels.valueNote(l10n, code)}'),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ),
      );
    }

    entries.add(
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(l10n.foodSearchAddToDiary),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => EntryEditorScreen(
                      controller: controller,
                      date: date ?? controller.selectedDate,
                      meal: meal,
                      food: food,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: Icon(food.isCustom ? Icons.edit_outlined : Icons.copy_outlined),
              label: Text(
                food.isCustom ? l10n.foodEdit : l10n.foodCopyAsCustom,
              ),
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        FoodEditorScreen(controller: controller, source: food),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: Text(l10n.commonDelete),
              onPressed: () => _delete(context, food),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.foodDetailTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: entries,
      ),
    );
  }
}
