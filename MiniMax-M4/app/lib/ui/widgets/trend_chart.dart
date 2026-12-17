import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';

/// Darstellungsart eines Verlaufs.
enum TrendChartStyle { bars, line }

/// Verlaufsdiagramm für Tageswerte.
///
/// Balken stehen für Tageswerte, eine Linie für Verläufe mit wenigen
/// Messpunkten (Gewicht). Tage ohne Daten werden als Lücke dargestellt.
class TrendChart extends StatelessWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.style,
    required this.semanticsLabel,
    required this.valueLabel,
    required this.dateLabel,
    this.goal,
    this.goalLabel,
    this.color,
    this.zeroBased = true,
    this.height = 200,
  });

  final List<TrendPoint> points;
  final TrendChartStyle style;
  final String semanticsLabel;
  final String Function(double value) valueLabel;
  final String Function(LocalDate date) dateLabel;
  final double? goal;
  final String? goalLabel;
  final Color? color;

  /// Bei false beginnt die Skala am kleinsten Wert statt bei null. Das ist
  /// für Größen wie Gewicht sinnvoll, deren Schwankung sonst nicht sichtbar
  /// wäre.
  final bool zeroBased;
  final double height;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final accent = color ?? theme.colorScheme.primary;
    final values = points.map((point) => point.value).whereType<double>().toList();
    const labelHeight = 22.0;
    final plotHeight = height - labelHeight;
    if (values.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            l10n.trendNoData,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    var maxValue = values.reduce((a, b) => a > b ? a : b);
    var minValue = values.reduce((a, b) => a < b ? a : b);
    if (goal != null && goal! > maxValue) maxValue = goal!;
    double scaleMin;
    double scaleMax;
    if (zeroBased) {
      scaleMin = 0;
      scaleMax = maxValue <= 0 ? 1.0 : maxValue * 1.12;
    } else {
      var range = maxValue - minValue;
      if (range <= 0) {
        range = maxValue.abs() * 0.05;
      }
      if (range <= 0) range = 1;
      scaleMin = minValue - range * 0.25;
      scaleMax = maxValue + range * 0.25;
    }
    final span = scaleMax - scaleMin;

    double fractionOf(double value) =>
        ((value - scaleMin) / span).clamp(0.0, 1.0).toDouble();

    return Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: plotHeight,
              child: Stack(
                children: <Widget>[
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      height: 1,
                      color: theme.colorScheme.outlineVariant,
                    ),
                  ),
                  if (goal != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: (plotHeight - fractionOf(goal!) * plotHeight)
                          .clamp(0.0, plotHeight - 1)
                          .toDouble(),
                      child: CustomPaint(
                        painter: _DashedLinePainter(
                          color: theme.colorScheme.tertiary,
                        ),
                        size: const Size(double.infinity, 1),
                      ),
                    ),
                  if (style == TrendChartStyle.bars)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: points.map((point) {
                        final value = point.value;
                        final barHeight = value == null
                            ? 2.0
                            : (fractionOf(value) * plotHeight)
                                .clamp(2.0, plotHeight)
                                .toDouble();
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: barHeight,
                                decoration: BoxDecoration(
                                  color: value == null
                                      ? theme.colorScheme.outlineVariant
                                      : accent,
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    )
                  else
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _LinePainter(
                          points: points,
                          fractionOf: fractionOf,
                          color: accent,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: labelHeight,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      dateLabel(points.first.date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (goal != null && goalLabel != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        goalLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    ),
                  Expanded(
                    child: Text(
                      dateLabel(points.last.date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  const _DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    const dash = 6.0;
    const gap = 4.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.points,
    required this.fractionOf,
    required this.color,
  });

  final List<TrendPoint> points;
  final double Function(double value) fractionOf;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final dotPaint = Paint()..color = color;
    final count = points.length;
    Offset? positionFor(int index) {
      final value = points[index].value;
      if (value == null) return null;
      final x = (index + 0.5) / count * size.width;
      final y = size.height - fractionOf(value) * size.height;
      return Offset(x, y.clamp(0.0, size.height).toDouble());
    }

    final path = Path();
    var open = false;
    for (var index = 0; index < count; index++) {
      final position = positionFor(index);
      if (position == null) {
        open = false;
        continue;
      }
      if (open) {
        path.lineTo(position.dx, position.dy);
      } else {
        path.moveTo(position.dx, position.dy);
        open = true;
      }
    }
    canvas.drawPath(path, linePaint);
    for (var index = 0; index < count; index++) {
      final position = positionFor(index);
      if (position != null) {
        canvas.drawCircle(position, 3, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.fractionOf != fractionOf ||
      oldDelegate.color != color;
}
