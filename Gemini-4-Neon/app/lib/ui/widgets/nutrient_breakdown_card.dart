import 'package:flutter/material.dart';

import '../../core/models/nutrients.dart';
import '../../l10n/app_localizations.dart';

/// Displays all 31 MorphHealth nutrients grouped cleanly into Energy & Macros,
/// Extended Nutrients, 13 Vitamins, and 8 Minerals (P03).
class NutrientBreakdownCard extends StatefulWidget {
  const NutrientBreakdownCard({
    super.key,
    required this.profile,
    this.recordedKeys,
    this.title,
    this.initiallyExpanded = false,
  });

  final NutrientProfile profile;

  /// When provided (e.g. daily totals), keys in [recordedKeys] display their
  /// exact value (including 0) while absent keys show `—`.
  /// When null (e.g. single food item), keys present in [profile] display their
  /// value and missing keys show `—`.
  final Set<NutrientKey>? recordedKeys;
  final String? title;
  final bool initiallyExpanded;

  @override
  State<NutrientBreakdownCard> createState() => _NutrientBreakdownCardState();
}

class _NutrientBreakdownCardState extends State<NutrientBreakdownCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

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
                  Icon(Icons.science_outlined, size: 20, color: scheme.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.title ?? l10n.allNutrients,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in NutrientGroup.values) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 6, bottom: 6),
                      child: Text(
                        l10n.nutrientGroupName(group),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                    for (final key in NutrientKey.byGroup(group))
                      _buildRow(context, l10n, key),
                    if (group != NutrientGroup.minerals)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Divider(),
                      ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    AppLocalizations l10n,
    NutrientKey key,
  ) {
    final hasValue = widget.recordedKeys != null
        ? widget.recordedKeys!.contains(key)
        : widget.profile.contains(key);
    final value = widget.profile.get(key);
    final display = hasValue && value != null
        ? l10n.formatNutrientValue(key, value)
        : '—';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.nutrientName(key),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: hasValue
                        ? Theme.of(context).colorScheme.onSurface
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Text(
            display,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                  color: hasValue
                      ? Theme.of(context).colorScheme.onSurface
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
