import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import '../shared/day.dart';
import '../shared/models.dart';

/// 7/28-Tage-Verlauf mit wählbarem Metrik-Filter.
class TrendScreen extends StatefulWidget {
  const TrendScreen({super.key});

  @override
  State<TrendScreen> createState() => _TrendScreenState();
}

class _TrendScreenState extends State<TrendScreen> {
  String _metric = 'calories';
  int _days = 28;

  static const metrics = [
    ('calories', 'trend.metric.calories'),
    ('protein', 'trend.metric.protein'),
    ('carbs', 'trend.metric.carbs'),
    ('fat', 'trend.metric.fat'),
    ('water', 'trend.metric.water'),
    ('caffeine', 'trend.metric.caffeine'),
    ('weight', 'trend.metric.weight'),
    ('symptoms', 'trend.metric.symptoms'),
  ];

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;

    final days = List.generate(_days, (i) => shiftDate(todayString(), -(_days - 1 - i)));
    final perDay = <double?>[];
    for (final d in days) {
      perDay.add(_valueFor(data, d, _metric));
    }
    final values = perDay.map((v) => v ?? 0).toList();
    final hasData = values.any((v) => v > 0);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('trend.title'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(l10n.t('trend.selectMetric'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: metrics.map((m) => ChoiceChip(
              label: Text(l10n.t(m.$2)),
              selected: _metric == m.$1,
              onSelected: (_) => setState(() => _metric = m.$1),
              visualDensity: VisualDensity.compact,
            )).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(l10n.t('trend.period.week'), style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(width: 8),
              ChoiceChip(label: const Text('7'), selected: _days == 7, onSelected: (_) => setState(() => _days = 7)),
              const SizedBox(width: 6),
              ChoiceChip(label: const Text('28'), selected: _days == 28, onSelected: (_) => setState(() => _days = 28)),
            ],
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: hasData
                  ? Column(
                      children: [
                        _TrendChart(
                          values: values,
                          days: days,
                          isLine: _metric == 'weight',
                          locale: data.settings.locale,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _dayLabel(days.first),
                            _dayLabel(days[days.length ~/ 2]),
                            _dayLabel(days.last),
                          ],
                        ),
                      ],
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l10n.t('trend.noData'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.t('trend.chart'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          ..._summaryRows(data, perDay, _metric),
        ],
      ),
    );
  }

  Widget _dayLabel(String date) {
    final d = DateTime.parse(date);
    return Text('${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 11, color: Color(0xFF8A9083)));
  }

  double? _valueFor(HealthData data, String date, String metric) {
    switch (metric) {
      case 'calories':
      case 'protein':
      case 'carbs':
      case 'fat':
        final day = nutritionDay(data, date, null);
        final key = switch (metric) {
          'calories' => 'energyKcal',
          'protein' => 'protein',
          'carbs' => 'carbs',
          _ => 'fat',
        };
        return day.totals[key];
      case 'water':
        return nutritionDay(data, date, null).waterMl.toDouble();
      case 'caffeine':
        final day = nutritionDay(data, date, null);
        return (day.foodCaffeineMg + day.loggedCaffeineMg).toDouble();
      case 'weight':
        WeightEntry? entry;
        for (final w in data.weightEntries) {
          if (w.date == date) {
            entry = w;
            break;
          }
        }
        if (entry == null) return null;
        return data.settings.weightUnit == 'lb' ? entry.kg * 2.20462 : entry.kg;
      case 'symptoms':
        final summary = symptomsDay(data, date);
        return summary.count == 0 ? null : summary.avgIntensity;
      default:
        return null;
    }
  }

  List<Widget> _summaryRows(HealthData data, List<double?> perDay, String metric) {
    final valid = perDay.whereType<double>().where((v) => v > 0).toList();
    if (valid.isEmpty) return [];
    final total = valid.reduce((a, b) => a + b);
    final avg = total / valid.length;
    final min = valid.reduce((a, b) => a < b ? a : b);
    final max = valid.reduce((a, b) => a > b ? a : b);
    final isDe = data.settings.locale.startsWith('de');
    final unit = _unitLabel(metric, data);

    String format(double v) {
      switch (metric) {
        case 'weight':
          return '${v.toStringAsFixed(1)} ${data.settings.weightUnit}';
        case 'symptoms':
          return v.toStringAsFixed(1);
        case 'water':
          return '${v.toStringAsFixed(0)} ml';
        case 'caffeine':
          return '${v.toStringAsFixed(0)} mg';
        case 'calories':
          return '${v.toStringAsFixed(0)} kcal';
        default:
          return '${v.toStringAsFixed(1)} $unit';
      }
    }

    return [
      _row(isDe ? 'Summe' : 'Total', format(total)),
      _row(isDe ? 'Durchschnitt' : 'Average', format(avg)),
      _row(isDe ? 'Minimum' : 'Min', format(min)),
      _row(isDe ? 'Maximum' : 'Max', format(max)),
    ];
  }

  String _unitLabel(String metric, HealthData data) {
    switch (metric) {
      case 'protein':
      case 'carbs':
      case 'fat':
        return 'g';
      default:
        return '';
    }
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  final List<double> values;
  final List<String> days;
  final bool isLine;
  final String locale;

  const _TrendChart({required this.values, required this.days, required this.isLine, required this.locale});

  @override
  Widget build(BuildContext context) {
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final minVal = values.reduce((a, b) => a < b ? a : b);
    final topPadding = 12.0;
    final bottomPadding = 28.0;
    final chartHeight = 200.0;
    return SizedBox(
      height: chartHeight + topPadding + bottomPadding,
      child: CustomPaint(
        painter: _TrendPainter(
          values: values,
          days: days,
          maxVal: maxVal == minVal ? minVal + 1 : maxVal,
          minVal: minVal,
          isLine: isLine,
        ),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  final List<double> values;
  final List<String> days;
  final double maxVal;
  final double minVal;
  final bool isLine;

  _TrendPainter({required this.values, required this.days, required this.maxVal, required this.minVal, required this.isLine});

  @override
  void paint(Canvas canvas, Size size) {
    final topPadding = 12.0;
    final bottomPadding = 28.0;
    final chartHeight = size.height - topPadding - bottomPadding;
    final chartBottom = size.height - bottomPadding;
    final chartWidth = size.width;
    final n = values.length;
    if (n == 0) return;

    final span = (maxVal - minVal).abs() < 0.001 ? 1.0 : maxVal - minVal;

    // Grid
    final gridPaint = Paint()
      ..color = const Color(0xFFEDE8DC)
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = topPadding + (chartHeight * i / 3);
      canvas.drawLine(Offset(0, y), Offset(chartWidth, y), gridPaint);
    }

    final fillPaint = Paint()
      ..color = const Color(0xFF33675B).withValues(alpha: 0.65);

    final linePaint = Paint()
      ..color = const Color(0xFF33675B)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final barWidth = isLine ? 0.0 : (size.width / n) * 0.65;

    if (isLine) {
      final path = Path();
      for (int i = 0; i < n; i++) {
        final ratio = (values[i] - minVal) / span;
        final x = ((chartWidth / n) * i) + (chartWidth / n) / 2;
        final y = chartBottom - (chartHeight * ratio);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, linePaint);
      for (int i = 0; i < n; i++) {
        final ratio = (values[i] - minVal) / span;
        final x = ((chartWidth / n) * i) + (chartWidth / n) / 2;
        final y = chartBottom - (chartHeight * ratio);
        canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = const Color(0xFF33675B));
      }
    } else {
      final radius = Radius.circular(4);
      for (int i = 0; i < n; i++) {
        final v = values[i];
        if (v <= 0) continue;
        final ratio = (v - minVal) / span;
        final x = ((chartWidth / n) * i) + (chartWidth / n) / 2;
        final y = chartBottom - (chartHeight * ratio);
        final height = chartBottom - y;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(x - barWidth / 2, y, barWidth, height),
          topLeft: radius,
          topRight: radius,
        );
        canvas.drawRRect(rect, fillPaint);
      }
    }

    // Tick-Markierungen (ohne Text)
    final tickPaint = Paint()..color = const Color(0xFF8A9083)..strokeWidth = 1;
    final labels = <int>{0, n ~/ 2, n - 1}.toList()..sort();
    for (final i in labels) {
      final x = ((chartWidth / n) * i) + (chartWidth / n) / 2;
      canvas.drawLine(Offset(x, chartBottom), Offset(x, chartBottom + 6), tickPaint);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => old.values != values || old.days != days;
}
