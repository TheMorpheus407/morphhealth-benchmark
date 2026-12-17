import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';
import 'common.dart';

/// Karte mit der persönlichen Zykluseinschätzung und ihrer Erklärung.
class ForecastCard extends StatelessWidget {
  const ForecastCard({
    super.key,
    required this.forecast,
    required this.accent,
  });

  final CycleForecast forecast;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final expected = forecast.expectedStart;
    final windowStart = forecast.windowStart;
    final windowEnd = forecast.windowEnd;
    String? expectedText;
    if (expected != null) {
      final days = forecast.daysUntilExpected ?? 0;
      final relative = days == 0
          ? l10n.cycleToday
          : (days > 0 ? l10n.cycleDaysUntil(days) : l10n.cycleOverdue);
      expectedText = '${Fmt.date(context, expected)} · $relative';
    }
    final median = forecast.medianCycleLength;
    final min = forecast.minCycleLength;
    final max = forecast.maxCycleLength;
    final medianPeriod = forecast.medianPeriodLength;
    return SectionCard(
      title: l10n.cycleForecast,
      subtitle: Labels.forecastStatus(l10n, forecast.status),
      icon: Icons.insights_outlined,
      accent: accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (expectedText != null)
            KeyValueRow(label: l10n.cycleExpectedStart, value: expectedText),
          if (windowStart != null && windowEnd != null)
            KeyValueRow(
              label: l10n.cycleWindow,
              value: l10n.cycleWindowRange(
                Fmt.dayMonth(context, windowStart),
                Fmt.dayMonth(context, windowEnd),
              ),
            ),
          if (forecast.cycleDay != null)
            KeyValueRow(
              label: l10n.cycleDayLabel,
              value: forecast.cycleDay.toString(),
            ),
          if (median != null)
            KeyValueRow(
              label: l10n.cycleMedianLength,
              value: '${Fmt.number(context, median, decimals: 0)} ${l10n.commonDays}${min != null && max != null ? ' ($min–$max)' : ''}',
            ),
          if (medianPeriod != null)
            KeyValueRow(
              label: l10n.cycleMedianPeriod,
              value: '${Fmt.number(context, medianPeriod, decimals: 0)} ${l10n.commonDays}',
            ),
          KeyValueRow(
            label: l10n.cycleRegularity,
            value: Labels.regularity(l10n, forecast.regularity),
          ),
          KeyValueRow(
            label: l10n.cycleConfidence,
            value: Labels.confidence(l10n, forecast.confidence),
          ),
          KeyValueRow(
            label: l10n.cycleHistory,
            value: l10n.cyclePeriodsRecorded(forecast.periodsRecorded),
          ),
          if (forecast.cyclesAnalyzed > 0)
            KeyValueRow(
              label: l10n.cycleCyclesAnalyzed(forecast.cyclesAnalyzed),
              value: forecast.cyclesExcluded > 0
                  ? l10n.cycleCyclesExcluded(forecast.cyclesExcluded)
                  : '',
            ),
          const SizedBox(height: 4),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              l10n.cycleWhy,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  forecast.explanation(locale),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.cycleForecastDisclaimer,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
