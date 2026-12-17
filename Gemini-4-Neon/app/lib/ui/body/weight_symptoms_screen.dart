import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/models/symptom_entry.dart';
import '../../core/models/user_preferences.dart';
import '../../core/models/weight_entry.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/entry_dialogs.dart';
import '../widgets/trend_chart.dart';

/// Combined Body screen hosting Weight (kg/lb + trend) and Symptoms (0..10 +
/// per-symptom trend), adapting seamlessly if only one of the two areas is visible (P05).
class WeightSymptomsScreen extends StatefulWidget {
  const WeightSymptomsScreen({
    super.key,
    required this.controller,
    this.initialTab = 0,
  });

  final AppController controller;
  final int initialTab;

  @override
  State<WeightSymptomsScreen> createState() => _WeightSymptomsScreenState();
}

class _WeightSymptomsScreenState extends State<WeightSymptomsScreen> {
  late int _tabIndex = widget.initialTab;
  int _weightRangeDays = 28; // 7, 28, 90, 0 (= all)
  int _symptomRangeDays = 28;
  String? _selectedSymptom;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = widget.controller;
    final showWeight = c.preferences.isModuleVisible(HealthModule.weight);
    final showSymptoms = c.preferences.isModuleVisible(HealthModule.symptoms);

    final activeIsWeight = showWeight && (!showSymptoms || _tabIndex == 0);

    return Scaffold(
      body: Column(
        children: [
          if (showWeight && showSymptoms)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: SegmentedButton<int>(
                segments: [
                  ButtonSegment(
                    value: 0,
                    icon: const Icon(Icons.monitor_weight_outlined, size: 18),
                    label: Text(l10n.weight),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: const Icon(Icons.healing_outlined, size: 18),
                    label: Text(l10n.symptoms),
                  ),
                ],
                selected: {_tabIndex},
                onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
              ),
            ),
          Expanded(
            child: activeIsWeight
                ? _buildWeightBody(context, l10n, c)
                : _buildSymptomsBody(context, l10n, c),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (activeIsWeight) {
            EntryDialogs.showWeightSheet(context, c);
          } else {
            EntryDialogs.showSymptomSheet(
              context,
              c,
              initialName: _selectedSymptom,
            );
          }
        },
        icon: const Icon(Icons.add),
        label: Text(activeIsWeight ? l10n.addWeight : l10n.addSymptom),
      ),
    );
  }

  Widget _buildWeightBody(
    BuildContext context,
    AppLocalizations l10n,
    AppController c,
  ) {
    final unit = c.preferences.weightUnit;
    final all = c.repository.allWeights;
    final latest = c.repository.latestWeight;
    final accent = MorphColors.weight(context);

    final cutoff = _weightRangeDays > 0
        ? c.today.subtractDays(_weightRangeDays - 1)
        : null;
    final filtered = cutoff == null
        ? all
        : all.where((w) => !w.date.isBefore(cutoff)).toList();

    final chartPoints = filtered
        .map(
          (w) => ChartPoint(
            date: w.date,
            value: w.valueIn(unit),
          ),
        )
        .toList();

    double? minV;
    double? maxV;
    double? avgV;
    if (filtered.isNotEmpty) {
      final vals = filtered.map((w) => w.valueIn(unit)).toList();
      minV = vals.reduce(min);
      maxV = vals.reduce(max);
      avgV = vals.fold<double>(0, (a, b) => a + b) / vals.length;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.weight,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        latest != null
                            ? '${l10n.formatNumber(latest.valueIn(unit))} ${unit.jsonValue}'
                            : '—',
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                      ),
                      if (latest != null)
                        Text(
                          l10n.formatDate(latest.date),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                SegmentedButton<WeightUnit>(
                  segments: const [
                    ButtonSegment(value: WeightUnit.kg, label: Text('kg')),
                    ButtonSegment(value: WeightUnit.lb, label: Text('lb')),
                  ],
                  selected: {unit},
                  onSelectionChanged: (s) => c.setWeightUnit(s.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.weightTrend,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final opt in [
                      (7, l10n.days7),
                      (28, l10n.days28),
                      (0, l10n.allTime),
                    ])
                      ChoiceChip(
                        label: Text(opt.$2),
                        selected: _weightRangeDays == opt.$1,
                        onSelected: (_) =>
                            setState(() => _weightRangeDays = opt.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TrendChart(
                  points: chartPoints,
                  color: accent,
                  unit: unit.jsonValue,
                  style: TrendChartStyle.line,
                  decimals: 1,
                ),
                if (avgV != null && minV != null && maxV != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.minimum}: ${l10n.formatNumber(minV)} ${unit.jsonValue}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${l10n.average}: ${l10n.formatNumber(avgV)} ${unit.jsonValue}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${l10n.maximum}: ${l10n.formatNumber(maxV)} ${unit.jsonValue}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('Einträge', 'Entries'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                if (all.isEmpty)
                  Text(
                    l10n.noEntriesYet,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  for (final entry in all.reversed.take(60)) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${l10n.formatNumber(entry.valueIn(unit))} ${unit.jsonValue}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        entry.note != null && entry.note!.isNotEmpty
                            ? '${l10n.formatDate(entry.date)} · ${entry.note}'
                            : l10n.formatDate(entry.date),
                      ),
                      trailing: const Icon(Icons.edit_outlined, size: 18),
                      onTap: () => EntryDialogs.showWeightSheet(
                        context,
                        c,
                        existing: entry,
                      ),
                    ),
                    const Divider(),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSymptomsBody(
    BuildContext context,
    AppLocalizations l10n,
    AppController c,
  ) {
    final accent = MorphColors.symptom(context);
    final distinctNames = c.repository.distinctSymptomNames;
    final activeSymptom = (_selectedSymptom != null &&
            distinctNames.any(
              (n) => n.toLowerCase() == _selectedSymptom!.toLowerCase(),
            ))
        ? distinctNames.firstWhere(
            (n) => n.toLowerCase() == _selectedSymptom!.toLowerCase(),
          )
        : (distinctNames.isNotEmpty ? distinctNames.first : null);

    final List<SymptomEntry> matching = activeSymptom != null
        ? c.repository.symptomsByName(activeSymptom)
        : const <SymptomEntry>[];

    final cutoff = _symptomRangeDays > 0
        ? c.today.subtractDays(_symptomRangeDays - 1)
        : null;
    final trendEntries = cutoff == null
        ? matching
        : matching.where((s) => !s.localDate.isBefore(cutoff)).toList();

    final chartPoints = trendEntries
        .map(
          (s) => ChartPoint(
            date: s.localDate,
            value: s.intensity.toDouble(),
          ),
        )
        .toList();

    final recentAll = List.of(c.repository.allSymptoms)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.symptomTrend,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final opt in [
                      (7, l10n.days7),
                      (28, l10n.days28),
                      (0, l10n.allTime),
                    ])
                      ChoiceChip(
                        label: Text(opt.$2),
                        selected: _symptomRangeDays == opt.$1,
                        onSelected: (_) =>
                            setState(() => _symptomRangeDays = opt.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (distinctNames.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      l10n.noEntriesYet,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else ...[
                  DropdownButtonFormField<String>(
                    initialValue: activeSymptom,
                    decoration: InputDecoration(
                      labelText: l10n.selectSymptom,
                      isDense: true,
                    ),
                    items: [
                      for (final name in distinctNames)
                        DropdownMenuItem(value: name, child: Text(name)),
                    ],
                    onChanged: (v) => setState(() => _selectedSymptom = v),
                  ),
                  const SizedBox(height: 12),
                  TrendChart(
                    points: chartPoints,
                    color: accent,
                    unit: '/ 10',
                    style: TrendChartStyle.line,
                    minY: 0,
                    maxY: 10,
                    decimals: 0,
                  ),
                  if (trendEntries.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.resultsCount(trendEntries.length),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '${l10n.average}: ${l10n.formatNumber(trendEntries.fold<double>(0, (a, e) => a + e.intensity) / trendEntries.length)} / 10',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          '${l10n.maximum}: ${trendEntries.map((e) => e.intensity).reduce(max)} / 10',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('Zuletzt erfasste Symptome', 'Recent symptoms'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                if (recentAll.isEmpty)
                  Text(
                    l10n.noEntriesYet,
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  for (final s in recentAll.take(80)) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        s.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        s.note != null && s.note!.isNotEmpty
                            ? '${l10n.formatDate(s.localDate)} · ${s.note}'
                            : l10n.formatDate(s.localDate),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${s.intensity} / 10',
                          style: TextStyle(
                            color: accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      onTap: () => EntryDialogs.showSymptomSheet(
                        context,
                        c,
                        existing: s,
                      ),
                    ),
                    const Divider(),
                  ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
