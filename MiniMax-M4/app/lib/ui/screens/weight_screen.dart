import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/entry_tiles.dart';
import '../widgets/trend_chart.dart';
import 'weight_editor_screen.dart';

/// Gewicht: aktueller Wert, Veränderung, Verlauf und Eintragsliste.
class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  int _days = 28;

  void _openEditor(BuildContext context, {WeightEntry? entry}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => WeightEditorScreen(
          controller: widget.controller,
          date: entry?.date ?? widget.controller.selectedDate,
          entry: entry,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = widget.controller;
    final service = controller.app.weight;
    final unit = controller.settings.weightUnit;
    final unitLabel = Labels.weightUnit(l10n, unit);
    final accent = MorphHealthTheme.areaColor(Area.weight, theme.brightness);
    final entries = service.entries().reversed.toList(growable: false);
    final latest = entries.isEmpty ? null : entries.first;
    final toUnit = unit == WeightUnit.kg ? 1.0 : kPoundsPerKilogram;
    final points = service
        .trend(days: _days, end: controller.today)
        .map(
          (point) => TrendPoint(
            date: point.date,
            value: point.value == null ? null : point.value! * toUnit,
            knownEntries: point.knownEntries,
            totalEntries: point.totalEntries,
          ),
        )
        .toList(growable: false);
    final values = points.map((point) => point.value).whereType<double>().toList();
    final average =
        values.isEmpty ? null : values.reduce((a, b) => a + b) / values.length;
    final change7 = service.changeOverDays(7, end: controller.today);
    final change28 = service.changeOverDays(28, end: controller.today);

    String changeText(double? kg) {
      if (kg == null) return l10n.commonNoData;
      final value = kg * toUnit;
      final sign = value > 0 ? '+' : '';
      return '$sign${Fmt.number(context, value, decimals: 1)} $unitLabel';
    }

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              SectionCard(
                title: l10n.weightLatest,
                icon: Icons.monitor_weight_outlined,
                accent: accent,
                trailing: FilledButton.tonalIcon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.weightAdd),
                  onPressed: () => _openEditor(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (latest == null)
                      EmptyHint(text: l10n.weightEmpty)
                    else ...<Widget>[
                      Text(
                        l10n.weightValueWithUnit(
                          Fmt.number(context, latest.valueIn(unit), decimals: 1),
                          unitLabel,
                        ),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      Text(
                        Fmt.dateWithWeekday(context, latest.date),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      KeyValueRow(
                        label: l10n.weightChange7,
                        value: changeText(change7),
                      ),
                      KeyValueRow(
                        label: l10n.weightChange28,
                        value: changeText(change28),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: l10n.weightTrend,
                icon: Icons.show_chart,
                accent: accent,
                trailing: SegmentedButton<int>(
                  segments: <ButtonSegment<int>>[
                    ButtonSegment<int>(value: 7, label: Text(l10n.trendRange7)),
                    ButtonSegment<int>(value: 28, label: Text(l10n.trendRange28)),
                  ],
                  selected: <int>{_days},
                  onSelectionChanged: (selection) =>
                      setState(() => _days = selection.first),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    TrendChart(
                      points: points,
                      style: TrendChartStyle.line,
                      zeroBased: false,
                      color: accent,
                      semanticsLabel: l10n.trendChartLabel(
                        l10n.weightTitle,
                        _days.toString(),
                      ),
                      valueLabel: (value) =>
                          '${Fmt.number(context, value, decimals: 1)} $unitLabel',
                      dateLabel: (date) => Fmt.dayMonth(context, date),
                    ),
                    if (average != null)
                      KeyValueRow(
                        label: l10n.weightAverage,
                        value: '${Fmt.number(context, average, decimals: 1)} $unitLabel',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Icon(Icons.list_alt, size: 20, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.weightList,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    entries.length.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (entries.isEmpty)
                Card(child: EmptyHint(text: l10n.weightEmpty)),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList.builder(
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: WeightTile(
                    entry: entry,
                    unit: unit,
                    onTap: () => _openEditor(context, entry: entry),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
