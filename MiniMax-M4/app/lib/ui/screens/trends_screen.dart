import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/trend_chart.dart';

enum _MetricKind { nutrient, water, caffeine, weight, symptom }

/// Verläufe über sieben und 28 Tage für Nährstoffe, Wasser, Koffein,
/// Gewicht und Symptome.
class TrendsScreen extends StatefulWidget {
  const TrendsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<TrendsScreen> createState() => _TrendsScreenState();
}

class _TrendsScreenState extends State<TrendsScreen> {
  _MetricKind _kind = _MetricKind.nutrient;
  Nutrient _nutrient = Nutrient.energyKcal;
  String? _symptom;
  int _days = 7;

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
    final app = controller.app;
    final end = controller.selectedDate;
    final knownNames = app.symptoms.knownNames();
    final symptom = _symptom != null && knownNames.contains(_symptom)
        ? _symptom
        : (knownNames.isEmpty ? null : knownNames.first);

    List<TrendPoint> points;
    String metricLabel;
    String unit;
    double? goal;
    String Function(double) format;
    Area area;
    TrendChartStyle style = TrendChartStyle.bars;
    bool zeroBased = true;
    int incompleteDays = 0;

    switch (_kind) {
      case _MetricKind.nutrient:
        points = app.nutrition.nutrientTrend(_nutrient, days: _days, end: end);
        metricLabel = Labels.nutrient(l10n, _nutrient);
        unit = _nutrient.unit;
        goal = controller.settings.goals.forNutrient(_nutrient);
        format = (value) => Fmt.nutrient(context, _nutrient, value);
        area = Area.nutrition;
        for (final point in points) {
          if (point.totalEntries > 0 && point.knownEntries < point.totalEntries) {
            incompleteDays++;
          }
        }
      case _MetricKind.water:
        points = app.nutrition.waterTrend(days: _days, end: end);
        metricLabel = l10n.trendMetricWater;
        unit = l10n.commonUnitMilliliter;
        goal = controller.settings.goals.waterMl;
        format = (value) => Fmt.number(context, value, decimals: 0);
        area = Area.nutrition;
      case _MetricKind.caffeine:
        points = app.nutrition.caffeineTrend(days: _days, end: end);
        metricLabel = l10n.trendMetricCaffeine;
        unit = l10n.commonMg;
        format = (value) => Fmt.number(context, value, decimals: 0);
        area = Area.nutrition;
      case _MetricKind.weight:
        final weightUnit = controller.settings.weightUnit;
        final factor = weightUnit == WeightUnit.kg ? 1.0 : kPoundsPerKilogram;
        points = app.weight
            .trend(days: _days, end: end)
            .map(
              (point) => TrendPoint(
                date: point.date,
                value: point.value == null ? null : point.value! * factor,
                knownEntries: point.knownEntries,
                totalEntries: point.totalEntries,
              ),
            )
            .toList(growable: false);
        metricLabel = l10n.trendMetricWeight;
        unit = Labels.weightUnit(l10n, weightUnit);
        format = (value) => Fmt.number(context, value, decimals: 1);
        area = Area.weight;
        style = TrendChartStyle.line;
        zeroBased = false;
      case _MetricKind.symptom:
        points = symptom == null
            ? const <TrendPoint>[]
            : app.symptoms.trend(symptom, days: _days, end: end);
        metricLabel = symptom ?? l10n.trendMetricSymptom;
        unit = '';
        format = (value) => value.toStringAsFixed(0);
        area = Area.symptoms;
    }

    final accent = MorphHealthTheme.areaColor(area, theme.brightness);
    final values = points.map((point) => point.value).whereType<double>().toList();
    final sum = values.isEmpty ? null : values.reduce((a, b) => a + b);
    final average = sum == null ? null : sum / values.length;
    final min = values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b);
    final max = values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);

    String withUnit(double? value) =>
        value == null ? l10n.commonNoData : format(value) + (unit.isEmpty ? '' : ' $unit');

    return Scaffold(
      appBar: AppBar(title: Text(l10n.trendTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          DateNavigator(
            date: end,
            today: controller.today,
            onChanged: controller.selectDate,
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DropdownButtonFormField<_MetricKind>(
                    initialValue: _kind,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l10n.trendMetric),
                    items: <DropdownMenuItem<_MetricKind>>[
                      DropdownMenuItem(
                        value: _MetricKind.nutrient,
                        child: Text(l10n.trendMetricNutrient),
                      ),
                      DropdownMenuItem(
                        value: _MetricKind.water,
                        child: Text(l10n.trendMetricWater),
                      ),
                      DropdownMenuItem(
                        value: _MetricKind.caffeine,
                        child: Text(l10n.trendMetricCaffeine),
                      ),
                      DropdownMenuItem(
                        value: _MetricKind.weight,
                        child: Text(l10n.trendMetricWeight),
                      ),
                      DropdownMenuItem(
                        value: _MetricKind.symptom,
                        child: Text(l10n.trendMetricSymptom),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _kind = value);
                    },
                  ),
                  if (_kind == _MetricKind.nutrient) ...<Widget>[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Nutrient>(
                      initialValue: _nutrient,
                      isExpanded: true,
                      decoration: InputDecoration(labelText: l10n.trendSelectNutrient),
                      items: Nutrient.values
                          .map(
                            (nutrient) => DropdownMenuItem<Nutrient>(
                              value: nutrient,
                              child: Text(
                                '${Labels.nutrient(l10n, nutrient)} (${nutrient.unit})',
                              ),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value != null) setState(() => _nutrient = value);
                      },
                    ),
                  ],
                  if (_kind == _MetricKind.symptom) ...<Widget>[
                    const SizedBox(height: 12),
                    if (knownNames.isEmpty)
                      Text(l10n.symptomEmpty)
                    else
                      DropdownButtonFormField<String>(
                        initialValue: symptom,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.trendSelectSymptom),
                        items: knownNames
                            .map(
                              (name) => DropdownMenuItem<String>(
                                value: name,
                                child: Text(name),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) => setState(() => _symptom = value),
                      ),
                  ],
                  const SizedBox(height: 12),
                  SegmentedButton<int>(
                    segments: <ButtonSegment<int>>[
                      ButtonSegment<int>(value: 7, label: Text(l10n.trendRange7)),
                      ButtonSegment<int>(value: 28, label: Text(l10n.trendRange28)),
                    ],
                    selected: <int>{_days},
                    onSelectionChanged: (selection) =>
                        setState(() => _days = selection.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: metricLabel,
            subtitle: l10n.trendDaysWithData(values.length),
            icon: Icons.show_chart,
            accent: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TrendChart(
                  points: points,
                  style: style,
                  zeroBased: zeroBased,
                  color: accent,
                  goal: goal,
                  goalLabel: goal == null
                      ? null
                      : '${l10n.trendGoal} ${format(goal)} $unit',
                  semanticsLabel: l10n.trendChartLabel(
                    metricLabel,
                    _days.toString(),
                  ),
                  valueLabel: format,
                  dateLabel: (date) => Fmt.dayMonth(context, date),
                ),
                const SizedBox(height: 8),
                KeyValueRow(label: l10n.trendAverage, value: withUnit(average)),
                KeyValueRow(label: l10n.trendMin, value: withUnit(min)),
                KeyValueRow(label: l10n.trendMax, value: withUnit(max)),
                if (_kind != _MetricKind.weight && _kind != _MetricKind.symptom)
                  KeyValueRow(label: l10n.trendSum, value: withUnit(sum)),
                if (incompleteDays > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.trendIncomplete(incompleteDays),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l10n.trendValues,
            icon: Icons.table_rows_outlined,
            accent: accent,
            child: Column(
              children: points.reversed
                  .map(
                    (point) => KeyValueRow(
                      label: '${Fmt.dayMonth(context, point.date)} · ${Fmt.weekdayShort(context, point.date.weekday)}',
                      value: point.value == null
                          ? l10n.trendNoValue
                          : withUnit(point.value),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }
}
