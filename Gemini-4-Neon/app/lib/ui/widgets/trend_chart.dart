import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/models/local_date.dart';
import '../../l10n/app_localizations.dart';

class ChartPoint {
  const ChartPoint({
    required this.date,
    required this.value,
    this.hasData = true,
    this.label,
  });

  final LocalDate date;
  final double value;
  final bool hasData;
  final String? label;
}

enum TrendChartStyle { bar, line }

/// Lightweight, high-contrast, accessible custom chart supporting 7-day,
/// 28-day, and longer histories with tap inspection and zero external chart bloat.
class TrendChart extends StatefulWidget {
  const TrendChart({
    super.key,
    required this.points,
    required this.color,
    required this.unit,
    this.style = TrendChartStyle.bar,
    this.goalLine,
    this.minY,
    this.maxY,
    this.decimals = 1,
    this.height = 170,
  });

  final List<ChartPoint> points;
  final Color color;
  final String unit;
  final TrendChartStyle style;
  final double? goalLine;
  final double? minY;
  final double? maxY;
  final int decimals;
  final double height;

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant TrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points.length != widget.points.length) {
      _selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activePoints = widget.points.where((p) => p.hasData).toList();
    if (widget.points.isEmpty || activePoints.isEmpty) {
      return SizedBox(
        height: 110,
        child: Center(
          child: Text(
            l10n.noEntriesYet,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    final values = activePoints.map((p) => p.value).toList();
    var computedMin = widget.style == TrendChartStyle.bar
        ? 0.0
        : values.reduce(min);
    var computedMax = values.reduce(max);
    if (widget.goalLine != null && widget.goalLine! > computedMax) {
      computedMax = widget.goalLine!;
    }
    if (widget.style == TrendChartStyle.line) {
      final pad = max(0.5, (computedMax - computedMin) * 0.15);
      computedMin = max(0.0, computedMin - pad);
      computedMax = computedMax + pad;
    } else if (computedMax <= 0) {
      computedMax = 1.0;
    } else {
      computedMax = computedMax * 1.12;
    }

    final effectiveMin = widget.minY ?? computedMin;
    final effectiveMax = max(effectiveMin + 0.1, widget.maxY ?? computedMax);

    final selected = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < widget.points.length)
        ? widget.points[_selectedIndex!]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selected != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${l10n.formatDate(selected.date)}: '
                  '${selected.hasData ? '${l10n.formatNumber(selected.value, decimals: widget.decimals)} ${widget.unit}' : '—'}',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _selectAtX(details.localPosition.dx, width),
              onHorizontalDragUpdate: (details) =>
                  _selectAtX(details.localPosition.dx, width),
              child: SizedBox(
                height: widget.height,
                width: width,
                child: CustomPaint(
                  painter: _TrendChartPainter(
                    points: widget.points,
                    color: widget.color,
                    gridColor: Theme.of(context).colorScheme.outlineVariant,
                    labelColor: Theme.of(context).colorScheme.onSurfaceVariant,
                    style: widget.style,
                    minY: effectiveMin,
                    maxY: effectiveMax,
                    goalLine: widget.goalLine,
                    selectedIndex: _selectedIndex,
                    formatNumber: (v) =>
                        l10n.formatNumber(v, decimals: widget.decimals),
                    formatShortDate: l10n.formatShortDate,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  void _selectAtX(double dx, double totalWidth) {
    const leftPad = 42.0;
    const rightPad = 8.0;
    final chartWidth = max(1.0, totalWidth - leftPad - rightPad);
    final rel = ((dx - leftPad) / chartWidth).clamp(0.0, 1.0);
    final idx = (rel * (widget.points.length - 1)).round();
    if (idx != _selectedIndex) {
      setState(() => _selectedIndex = idx);
    }
  }
}

class _TrendChartPainter extends CustomPainter {
  _TrendChartPainter({
    required this.points,
    required this.color,
    required this.gridColor,
    required this.labelColor,
    required this.style,
    required this.minY,
    required this.maxY,
    required this.goalLine,
    required this.selectedIndex,
    required this.formatNumber,
    required this.formatShortDate,
  });

  final List<ChartPoint> points;
  final Color color;
  final Color gridColor;
  final Color labelColor;
  final TrendChartStyle style;
  final double minY;
  final double maxY;
  final double? goalLine;
  final int? selectedIndex;
  final String Function(double) formatNumber;
  final String Function(LocalDate) formatShortDate;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 44.0;
    const rightPad = 8.0;
    const topPad = 10.0;
    const bottomPad = 24.0;

    final chartRect = Rect.fromLTWH(
      leftPad,
      topPad,
      max(1.0, size.width - leftPad - rightPad),
      max(1.0, size.height - topPad - bottomPad),
    );

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.7)
      ..strokeWidth = 1;

    final span = max(0.0001, maxY - minY);
    double yFor(double v) {
      final norm = ((v - minY) / span).clamp(0.0, 1.0);
      return chartRect.bottom - norm * chartRect.height;
    }

    // Horizontal grid lines (min, mid, max)
    final gridValues = [minY, (minY + maxY) / 2, maxY];
    for (final gv in gridValues) {
      final y = yFor(gv);
      canvas.drawLine(
        Offset(chartRect.left, y),
        Offset(chartRect.right, y),
        gridPaint,
      );
      _drawText(
        canvas,
        formatNumber(gv),
        Offset(0, y - 7),
        maxWidth: leftPad - 6,
        align: TextAlign.right,
      );
    }

    // Optional dashed goal reference line
    if (goalLine != null && goalLine! >= minY && goalLine! <= maxY) {
      final gy = yFor(goalLine!);
      final goalPaint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..strokeWidth = 1.4;
      const dash = 5.0;
      const gap = 4.0;
      var x = chartRect.left;
      while (x < chartRect.right) {
        canvas.drawLine(
          Offset(x, gy),
          Offset(min(x + dash, chartRect.right), gy),
          goalPaint,
        );
        x += dash + gap;
      }
    }

    final n = points.length;
    if (style == TrendChartStyle.bar) {
      final slotW = chartRect.width / max(1, n);
      final barW = min(22.0, max(3.0, slotW * 0.64));
      for (var i = 0; i < n; i++) {
        final pt = points[i];
        final cx = chartRect.left + slotW * (i + 0.5);
        final isSel = selectedIndex == i;
        if (!pt.hasData && pt.value <= 0) continue;
        final topY = yFor(pt.value);
        final barRect = RRect.fromRectAndCorners(
          Rect.fromLTRB(cx - barW / 2, topY, cx + barW / 2, chartRect.bottom),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        final paint = Paint()
          ..color = isSel ? color : color.withValues(alpha: 0.72);
        canvas.drawRRect(barRect, paint);
      }
    } else {
      // Line chart with area tint and data point markers
      final path = Path();
      final fillPath = Path();
      final coords = <Offset>[];
      final stepX = n > 1 ? chartRect.width / (n - 1) : 0.0;
      var started = false;
      for (var i = 0; i < n; i++) {
        final pt = points[i];
        if (!pt.hasData) continue;
        final x = n == 1 ? chartRect.center.dx : chartRect.left + stepX * i;
        final y = yFor(pt.value);
        final pos = Offset(x, y);
        coords.add(pos);
        if (!started) {
          path.moveTo(x, y);
          fillPath.moveTo(x, chartRect.bottom);
          fillPath.lineTo(x, y);
          started = true;
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
      }
      if (coords.length >= 2) {
        fillPath.lineTo(coords.last.dx, chartRect.bottom);
        fillPath.close();
        canvas.drawPath(
          fillPath,
          Paint()..color = color.withValues(alpha: 0.12),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      for (var i = 0; i < n; i++) {
        final pt = points[i];
        if (!pt.hasData) continue;
        final x = n == 1 ? chartRect.center.dx : chartRect.left + stepX * i;
        final y = yFor(pt.value);
        final isSel = selectedIndex == i;
        canvas.drawCircle(
          Offset(x, y),
          isSel ? 5.5 : (n <= 15 ? 3.8 : 2.8),
          Paint()..color = color,
        );
        if (isSel) {
          canvas.drawCircle(
            Offset(x, y),
            8.5,
            Paint()..color = color.withValues(alpha: 0.24),
          );
        }
      }
    }

    // X-axis labels (first, middle, last)
    final indices = n <= 1
        ? [0]
        : n == 2
            ? [0, 1]
            : [0, n ~/ 2, n - 1];
    for (final idx in indices) {
      final frac = n <= 1 ? 0.5 : idx / (n - 1);
      final x = chartRect.left + frac * chartRect.width;
      final align = idx == 0
          ? TextAlign.left
          : idx == n - 1
              ? TextAlign.right
              : TextAlign.center;
      final labelW = 64.0;
      final dx = switch (align) {
        TextAlign.left => x,
        TextAlign.right => x - labelW,
        _ => x - labelW / 2,
      };
      _drawText(
        canvas,
        formatShortDate(points[idx].date),
        Offset(dx.clamp(0.0, size.width - labelW), chartRect.bottom + 6),
        maxWidth: labelW,
        align: align,
      );
    }
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset offset, {
    required double maxWidth,
    TextAlign align = TextAlign.left,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: 11, color: labelColor),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: 1,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter old) =>
      old.points != points ||
      old.selectedIndex != selectedIndex ||
      old.color != color ||
      old.goalLine != goalLine;
}
