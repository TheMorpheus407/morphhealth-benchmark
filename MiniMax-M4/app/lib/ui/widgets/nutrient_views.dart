import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';

/// Eine Zeile der Nährwerttabelle.
class NutrientValueRow extends StatelessWidget {
  const NutrientValueRow({
    super.key,
    required this.nutrient,
    required this.value,
    this.coverage,
  });

  final Nutrient nutrient;

  /// Wert oder null, wenn er unbekannt ist.
  final double? value;
  final NutrientCoverage? coverage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final known = value != null;
    final incomplete = coverage != null && coverage!.isIncomplete(nutrient);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(Labels.nutrient(l10n, nutrient)),
                if (incomplete)
                  Text(
                    l10n.nutritionCoverage(
                      coverage!.knownFor(nutrient).toString(),
                      coverage!.total.toString(),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            known
                ? Fmt.nutrientWithUnit(context, nutrient, value!)
                : '— ${l10n.nutritionUnknown}',
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: known ? FontWeight.w600 : FontWeight.w400,
              color: known
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Alle Nährstoffe, nach Gruppen gegliedert und aufklappbar.
class NutrientGroupList extends StatelessWidget {
  const NutrientGroupList({
    super.key,
    required this.values,
    this.coverage,
    this.initiallyExpanded = false,
    this.groups,
  });

  final NutrientMap values;
  final NutrientCoverage? coverage;
  final bool initiallyExpanded;
  final List<NutrientGroup>? groups;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final selected = groups ?? NutrientGroup.values;
    return Column(
      children: selected.map((group) {
        final nutrients = Nutrient.ofGroup(group);
        final hasAny = nutrients.any(values.containsKey);
        return ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text(
            Labels.nutrientGroup(l10n, group),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: hasAny
              ? null
              : Text(
                  l10n.commonNoData,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
          children: nutrients
              .map(
                (nutrient) => NutrientValueRow(
                  nutrient: nutrient,
                  value: values[nutrient],
                  coverage: coverage,
                ),
              )
              .toList(growable: false),
        );
      }).toList(growable: false),
    );
  }
}

/// Kurzübersicht: Kalorien und die drei Makronährstoffe.
class NutrientSummaryGrid extends StatelessWidget {
  const NutrientSummaryGrid({
    super.key,
    required this.values,
    this.goals,
    this.color,
  });

  final NutrientMap values;
  final Goals? goals;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 520 ? 4 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: Nutrient.headline.map((nutrient) {
            final known = values.containsKey(nutrient);
            final goal = goals?.forNutrient(nutrient);
            return SizedBox(
              width: width,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      Labels.nutrient(l10n, nutrient),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      known
                          ? Fmt.nutrient(context, nutrient, values[nutrient]!)
                          : '—',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                    Text(
                      known
                          ? nutrient.unit +
                              (goal != null
                                  ? ' · ${l10n.nutritionGoalOf(
                                        Fmt.nutrient(context, nutrient, goal),
                                      )}'
                                  : '')
                          : l10n.nutritionUnknown,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        );
      },
    );
  }
}
