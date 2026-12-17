import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';
import 'common.dart';

/// Zeile eines Verzehreintrags mit Kalorien und Makronährstoffen.
class DiaryEntryTile extends StatelessWidget {
  const DiaryEntryTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.menu,
  });

  final DiaryEntry entry;
  final VoidCallback onTap;
  final Widget? menu;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final nutrients = entry.nutrients;
    final parts = <String>[
      '${Fmt.number(context, entry.quantity, decimals: 2)} ${Labels.quantityUnit(l10n, entry.unit)}',
      if (nutrients.knows(Nutrient.energyKcal))
        '${Fmt.nutrient(context, Nutrient.energyKcal, nutrients.valueOf(Nutrient.energyKcal))} ${l10n.commonKcal}',
      if (nutrients.knows(Nutrient.protein))
        '${Labels.nutrient(l10n, Nutrient.protein)} ${Fmt.nutrient(context, Nutrient.protein, nutrients.valueOf(Nutrient.protein))} g',
      if (nutrients.knows(Nutrient.carbohydrates))
        '${Labels.nutrient(l10n, Nutrient.carbohydrates)} ${Fmt.nutrient(context, Nutrient.carbohydrates, nutrients.valueOf(Nutrient.carbohydrates))} g',
      if (nutrients.knows(Nutrient.fat))
        '${Labels.nutrient(l10n, Nutrient.fat)} ${Fmt.nutrient(context, Nutrient.fat, nutrients.valueOf(Nutrient.fat))} g',
    ];
    return ListTile(
      title: Text(
        entry.brand == null || entry.brand!.isEmpty
            ? entry.foodName
            : '${entry.foodName} · ${entry.brand!}',
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            parts.join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (entry.time != null || entry.approximate)
            Text(
              <String>[
                if (entry.time != null) entry.time!,
                if (entry.approximate) l10n.nutritionEntryApproximate,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      isThreeLine: entry.time != null || entry.approximate,
      onTap: onTap,
      trailing: menu,
    );
  }
}

/// Zeile eines Wassereintrags.
class WaterTile extends StatelessWidget {
  const WaterTile({
    super.key,
    required this.log,
    required this.onTap,
    this.trailing,
  });

  final WaterLog log;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: const Icon(Icons.water_drop_outlined),
      title: Text(
        '${Fmt.number(context, log.amountMl, decimals: 0)} ml',
      ),
      subtitle: <String>[
        if (log.time != null) log.time!,
        if (log.note != null) log.note!,
      ].isEmpty
          ? null
          : Text(
              <String>[
                if (log.time != null) log.time!,
                if (log.note != null) log.note!,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      onTap: onTap,
      trailing: trailing,
    );
  }
}

/// Zeile eines Koffeineintrags.
class CaffeineTile extends StatelessWidget {
  const CaffeineTile({
    super.key,
    required this.log,
    required this.onTap,
    this.trailing,
  });

  final CaffeineLog log;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: const Icon(Icons.coffee_outlined),
      title: Text(
        '${Fmt.number(context, log.amountMg, decimals: 0)} mg${log.label == null ? '' : ' · ${log.label!}'}',
      ),
      subtitle: <String>[
        if (log.time != null) log.time!,
        if (log.note != null) log.note!,
      ].isEmpty
          ? null
          : Text(
              <String>[
                if (log.time != null) log.time!,
                if (log.note != null) log.note!,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      onTap: onTap,
      trailing: trailing,
    );
  }
}

/// Zeile eines Gewichtseintrags.
class WeightTile extends StatelessWidget {
  const WeightTile({
    super.key,
    required this.entry,
    required this.unit,
    required this.onTap,
    this.showDate = true,
  });

  final WeightEntry entry;
  final WeightUnit unit;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      leading: const Icon(Icons.monitor_weight_outlined),
      title: Text(
        '${Fmt.number(context, entry.valueIn(unit), decimals: 1)} ${Labels.weightUnit(l10n, unit)}',
      ),
      subtitle: <String>[
        if (showDate) Fmt.dateWithWeekday(context, entry.date),
        if (entry.time != null) entry.time!,
        if (entry.note != null) entry.note!,
      ].isEmpty
          ? null
          : Text(
              <String>[
                if (showDate) Fmt.dateWithWeekday(context, entry.date),
                if (entry.time != null) entry.time!,
                if (entry.note != null) entry.note!,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
      onTap: onTap,
    );
  }
}

/// Zeile eines Symptomeintrags.
class SymptomTile extends StatelessWidget {
  const SymptomTile({
    super.key,
    required this.entry,
    required this.onTap,
    this.showDate = false,
  });

  final SymptomEntry entry;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      title: Text(entry.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Row(
              children: <Widget>[
                Expanded(child: IntensityBar(value: entry.intensity)),
                const SizedBox(width: 8),
                Text(
                  l10n.symptomIntensityValue(entry.intensity.toString()),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (showDate || entry.time != null || entry.note != null)
            Text(
              <String>[
                if (showDate) Fmt.dateWithWeekday(context, entry.date),
                if (entry.time != null) entry.time!,
                if (entry.note != null) entry.note!,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      isThreeLine: true,
      onTap: onTap,
    );
  }
}
