import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/i18n.dart';
import '../core/nutrients.dart';

String fmt(double value, [int decimals = 1]) {
  final text = value.toStringAsFixed(decimals);
  return text.contains('.') ? text.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '') : text;
}

double? parseNum(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

String formatDay(String day, L10n l) {
  if (day.isEmpty) return '';
  final parts = day.split('-');
  if (parts.length != 3) return day;
  final month = int.tryParse(parts[1]) ?? 1;
  final label = l.months[(month - 1).clamp(0, 11)];
  return l.isGerman
      ? '${parts[2]}. $label ${parts[0]}'
      : '$label ${parts[2]}, ${parts[0]}';
}

String timeOf(String at) =>
    at.length >= 16 ? at.substring(11, 16) : '';

Future<bool> confirmDialog(
  BuildContext context,
  String message,
  L10n l,
) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l.t('delete')),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  const SectionCard({
    super.key,
    required this.title,
    this.trailing,
    this.padding,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class DayNavigator extends StatelessWidget {
  final String day;
  final L10n l;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToday;

  const DayNavigator({
    super.key,
    required this.day,
    required this.l,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: l.t('back'),
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
        ),
        Expanded(
          child: Center(
            child: GestureDetector(
              onTap: onToday,
              child: Text(
                formatDay(day, l),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l.t('next'),
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}

class NutrientGrid extends StatelessWidget {
  final Map<String, double> values;
  final L10n l;
  final bool showAll;
  final int columns;

  const NutrientGrid({
    super.key,
    required this.values,
    required this.l,
    this.showAll = false,
    this.columns = 2,
  });

  @override
  Widget build(BuildContext context) {
    final defs = nutrients.where((n) => showAll || n.primary).toList();
    final rows = <Widget>[];
    for (var i = 0; i < defs.length; i += columns) {
      final cells = <Widget>[];
      for (final def in defs.skip(i).take(columns)) {
        if (cells.isNotEmpty) cells.add(const SizedBox(width: 6));
        cells.add(
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    def.label(l.locale),
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${fmt(values[def.key] ?? 0)} ${def.unit}',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: cells),
      ));
    }
    return Column(children: rows);
  }
}

class ProgressRow extends StatelessWidget {
  final String label;
  final double value;
  final double goal;
  final String unit;

  const ProgressRow({
    super.key,
    required this.label,
    required this.value,
    required this.goal,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    final fraction = goal <= 0 ? 0.0 : (value / goal).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text('${fmt(value)} / ${fmt(goal)} $unit'),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
        ],
      ),
    );
  }
}

class LineChart extends StatelessWidget {
  final List<double> values;
  final double? goal;
  final Color color;

  const LineChart({
    super.key,
    required this.values,
    this.goal,
    this.color = Colors.teal,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: CustomPaint(
        painter: _LinePainter(values, goal, color),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<double> values;
  final double? goal;
  final Color color;

  _LinePainter(this.values, this.goal, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()
      ..color = Colors.grey.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), background);
    }
    if (values.isEmpty) return;
    final max = math.max(
      values.fold<double>(0, (a, b) => math.max(a, b)),
      goal ?? 0,
    );
    final safeMax = max <= 0 ? 1.0 : max * 1.1;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * i / (values.length - 1);
      final y = size.height - (values[i] / safeMax) * size.height;
      points.add(Offset(x, y));
    }
    for (var i = 1; i < points.length; i++) {
      canvas.drawLine(points[i - 1], points[i], paint);
    }
    final dot = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 3, dot);
    }
    if (goal != null && goal! > 0) {
      final y = size.height - (goal! / safeMax) * size.height;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()
          ..color = Colors.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.goal != goal;
}
