import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';
import 'nutrient_views.dart';

/// Kurzbeschreibung der Nährwerte einer Bezugsgröße.
String basisSummary(
  BuildContext context, {
  required NutrientMap? per100g,
  required NutrientMap? per100ml,
  required NutrientMap? perPortion,
}) {
  final l10n = AppLocalizations.of(context);
  NutrientMap? values;
  String label;
  if (per100g != null && per100g.isNotEmpty) {
    values = per100g;
    label = l10n.foodBasis100g;
  } else if (per100ml != null && per100ml.isNotEmpty) {
    values = per100ml;
    label = l10n.foodBasis100ml;
  } else if (perPortion != null && perPortion.isNotEmpty) {
    values = perPortion;
    label = l10n.foodBasisPortion;
  } else {
    return l10n.foodSearchNoNutrients;
  }
  final energy = values[Nutrient.energyKcal];
  final count = values.length;
  final energyText = energy == null
      ? ''
      : '${Fmt.nutrient(context, Nutrient.energyKcal, energy)} ${l10n.commonKcal}';
  final countText = l10n.foodSearchNutrientCount(count);
  return <String>[label, if (energyText.isNotEmpty) energyText, countText]
      .join(' · ');
}

/// Zeile eines lokalen Lebensmittels.
class LocalFoodTile extends StatelessWidget {
  const LocalFoodTile({
    super.key,
    required this.food,
    required this.onOpen,
    required this.onDetails,
    required this.onToggleFavorite,
  });

  final FoodItem food;
  final VoidCallback onOpen;
  final VoidCallback onDetails;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final subtitle = <String>[
      if (food.brand != null && food.brand!.isNotEmpty) food.brand!,
      basisSummary(
        context,
        per100g: food.per100g,
        per100ml: food.per100ml,
        perPortion: food.perPortion,
      ),
    ].join(' · ');
    return ListTile(
      title: Text(food.nameFor(locale)),
      subtitle: Text(subtitle),
      onTap: onOpen,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            tooltip: food.isFavorite
                ? l10n.foodFavoriteRemove
                : l10n.foodFavoriteAdd,
            icon: Icon(
              food.isFavorite ? Icons.star : Icons.star_border,
              color: food.isFavorite
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            onPressed: onToggleFavorite,
          ),
          IconButton(
            tooltip: l10n.foodSearchOpenDetails,
            icon: const Icon(Icons.info_outline),
            onPressed: onDetails,
          ),
        ],
      ),
    );
  }
}

/// Zeile eines Treffers aus Open Food Facts.
class RemoteFoodTile extends StatelessWidget {
  const RemoteFoodTile({
    super.key,
    required this.draft,
    required this.onOpen,
    required this.onDetails,
  });

  final OffProductDraft draft;
  final VoidCallback onOpen;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final subtitle = <String>[
      if (draft.brand != null && draft.brand!.isNotEmpty) draft.brand!,
      basisSummary(
        context,
        per100g: draft.per100g,
        per100ml: draft.per100ml,
        perPortion: draft.perPortion,
      ),
      if (draft.barcode != null) draft.barcode!,
    ].join(' · ');
    return ListTile(
      title: Text(draft.nameForLocale(locale)),
      subtitle: Text(subtitle),
      onTap: onOpen,
      trailing: IconButton(
        tooltip: l10n.foodSearchOpenDetails,
        icon: const Icon(Icons.info_outline),
        onPressed: onDetails,
      ),
    );
  }
}

/// Details eines Produkts aus einer Suchantwort.
class DraftDetailsSheet extends StatelessWidget {
  const DraftDetailsSheet({super.key, required this.draft});

  final OffProductDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final values = draft.per100g ?? draft.per100ml ?? draft.perPortion;
    final unknownUnits = draft.stats['skipped_unknown_unit'];
    final implausible = draft.stats['skipped_implausible'];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            Text(
              draft.nameForLocale(locale),
              style: theme.textTheme.titleLarge,
            ),
            if (draft.brand != null)
              Text(
                draft.brand!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            if (draft.barcode != null)
              Text(
                '${l10n.foodBarcode}: ${draft.barcode!}',
                style: theme.textTheme.bodySmall,
              ),
            const SizedBox(height: 12),
            if (values == null || values.isEmpty)
              Text(l10n.foodSearchNoNutrients)
            else ...<Widget>[
              NutrientSummaryGrid(values: values),
              const SizedBox(height: 8),
              NutrientGroupList(values: values),
            ],
            if (draft.valueNotes.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              Text(
                l10n.foodValueNotes,
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              for (final code in draft.valueNotes)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• ${Labels.valueNote(l10n, code)}'),
                ),
            ],
            if (unknownUnits is int && unknownUnits > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${l10n.valueNote_skipped_unknown_unit(unknownUnits)}'),
              ),
            if (implausible is int && implausible > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${l10n.valueNote_skipped_implausible(implausible)}'),
              ),
          ],
        ),
      ),
    );
  }
}
