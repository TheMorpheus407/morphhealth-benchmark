import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ui/common.dart';

String localizedNumber(BuildContext context, num value, {int decimals = 3}) {
  final fixed = value.toStringAsFixed(decimals);
  final formatted = fixed.contains('.') && !fixed.contains('e')
      ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
      : fixed;
  if (formatted.isEmpty || formatted == '-') return '0';
  return english(context) ? formatted : formatted.replaceAll('.', ',');
}

String numberInput(BuildContext context, num? value) {
  if (value == null) return '';
  final plain = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toString();
  return english(context) ? plain : plain.replaceAll('.', ',');
}

double? parseInput(String? raw) {
  final value = double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
  return value != null && value.isFinite ? value : null;
}

String unitLabel(BuildContext context, String unit) => switch (unit) {
  'portion' => tr(context, 'Portionen', 'servings'),
  _ => unit,
};

String mealLabel(BuildContext context, String meal) => switch (meal) {
  'breakfast' => tr(context, 'Frühstück', 'Breakfast'),
  'lunch' => tr(context, 'Mittagessen', 'Lunch'),
  'dinner' => tr(context, 'Abendessen', 'Dinner'),
  _ => tr(context, 'Snack', 'Snack'),
};

String drinkLabel(BuildContext context, String drink) => drink == 'water'
    ? tr(context, 'Wasser', 'Water')
    : tr(context, 'Koffein', 'Caffeine');

String trackingTimeNow() {
  final time = DateTime.now();
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

num weightInUnit(num kg, String unit) => unit == 'lb' ? kg / 0.45359237 : kg;

double weightInKg(double amount, String unit) =>
    unit == 'lb' ? amount * 0.45359237 : amount;

String? positiveNumberError(BuildContext context, String? raw) {
  final value = parseInput(raw);
  if (value != null && value > 0 && value <= 1e12) return null;
  if (value != null && value > 1e12) return _numberTooLarge(context);
  return tr(
    context,
    'Gib eine Zahl größer als 0 ein.',
    'Enter a number greater than 0.',
  );
}

String? optionalNumberError(
  BuildContext context,
  String? raw, {
  bool allowZero = true,
}) {
  if ((raw ?? '').trim().isEmpty) return null;
  if (!allowZero) return positiveNumberError(context, raw);
  final value = parseInput(raw);
  if (value != null && value >= 0 && value <= 1e12) return null;
  if (value != null && value > 1e12) return _numberTooLarge(context);
  return tr(context, 'Gib eine Zahl ab 0 ein.', 'Enter a number of 0 or more.');
}

String _numberTooLarge(BuildContext context) => tr(
  context,
  'Die Zahl darf höchstens 1.000.000.000.000 sein.',
  'The number must be 1,000,000,000,000 or less.',
);

String trackingDisplayTime(BuildContext context, String time) {
  final parts = time.split(':');
  return TimeOfDay(
    hour: int.parse(parts[0]),
    minute: int.parse(parts[1]),
  ).format(context);
}

Future<bool> trackingAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
    return true;
  } catch (_) {
    if (context.mounted) {
      message(
        context,
        tr(
          context,
          'Speichern fehlgeschlagen.',
          'Could not save your changes.',
        ),
      );
    }
    return false;
  }
}

Future<bool> confirmTrackingDelete(BuildContext context) => confirmAction(
  context,
  title: tr(context, 'Eintrag löschen?', 'Delete entry?'),
  description: tr(
    context,
    'Der Eintrag wird aus dem Tagebuch entfernt.',
    'This removes the entry from your diary.',
  ),
  action: tr(context, 'Löschen', 'Delete'),
  destructive: true,
);

Future<void> openTrackingPage(BuildContext context, Widget page) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => page, fullscreenDialog: true));
}

class TrackingPanel extends StatelessWidget {
  const TrackingPanel({
    super.key,
    required this.child,
    this.color,
    this.padding,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: color ?? scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: .55)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}

class TrackingSection extends StatelessWidget {
  const TrackingSection(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 5, bottom: 6),
      child: SectionHeading(title: title, trailing: action),
    );
  }
}

class TrackingHint extends StatelessWidget {
  const TrackingHint(this.text, {super.key, this.icon = Icons.notes_rounded});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return TrackingPanel(
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

class TrackingEditor extends StatelessWidget {
  const TrackingEditor({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
    this.onDelete,
    this.saving = false,
  });

  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback onSave;
  final VoidCallback? onDelete;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: saving ? null : onSave,
                icon: saving
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_rounded),
                label: Text(tr(context, 'Speichern', 'Save')),
              ),
              if (onDelete != null)
                TextButton.icon(
                  onPressed: saving ? null : onDelete,
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(tr(context, 'Löschen', 'Delete')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class TrackingNumberField extends StatelessWidget {
  const TrackingNumberField({
    super.key,
    required this.controller,
    required this.label,
    this.unit,
    this.optional = false,
    this.allowZero = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? unit;
  final bool optional;
  final bool allowZero;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      onChanged: onChanged,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(labelText: label, suffixText: unit),
      validator: (raw) => optional || allowZero
          ? optionalNumberError(context, raw, allowZero: allowZero)
          : positiveNumberError(context, raw),
    );
  }
}

class TrackingDateTimeFields extends StatelessWidget {
  const TrackingDateTimeFields({
    super.key,
    required this.date,
    required this.onDate,
    this.time,
    this.onTime,
  });

  final String date;
  final String? time;
  final ValueChanged<String> onDate;
  final ValueChanged<String?>? onTime;

  Future<void> _chooseTime(BuildContext context) async {
    final parts = time?.split(':');
    final existing = parts == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    final chosen = await showTimePicker(
      context: context,
      initialTime: existing,
    );
    if (context.mounted && chosen != null) {
      onTime!(
        '${chosen.hour.toString().padLeft(2, '0')}:${chosen.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TrackingPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: Text(tr(context, 'Datum', 'Date')),
            subtitle: Text(displayDate(context, date)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () async {
              final result = await pickDay(context, date);
              if (context.mounted && result != null) onDate(result);
            },
          ),
          if (onTime != null) ...[
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.schedule_rounded),
              title: Text(tr(context, 'Uhrzeit', 'Time')),
              subtitle: Text(
                time == null
                    ? tr(context, 'Ohne Uhrzeit', 'No time')
                    : trackingDisplayTime(context, time!),
              ),
              trailing: time == null
                  ? const Icon(Icons.chevron_right_rounded)
                  : IconButton(
                      onPressed: () => onTime!(null),
                      tooltip: tr(context, 'Uhrzeit entfernen', 'Clear time'),
                      icon: const Icon(Icons.close_rounded),
                    ),
              onTap: () => _chooseTime(context),
            ),
          ],
        ],
      ),
    );
  }
}

class TrackingTrend extends StatelessWidget {
  const TrackingTrend({
    super.key,
    required this.values,
    required this.endDate,
    required this.days,
    required this.onDays,
    required this.label,
    this.unit,
    this.minimum,
    this.maximum,
    this.decimals = 1,
  });

  final Map<String, double> values;
  final String endDate;
  final int days;
  final ValueChanged<int> onDays;
  final String label;
  final String? unit;
  final double? minimum;
  final double? maximum;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final end = parseDay(endDate);
    final proposedStart = end.subtract(Duration(days: days - 1));
    final start = proposedStart.year < 1 ? DateTime.utc(1) : proposedStart;
    final daySpan = math.max(1, end.difference(start).inDays);
    final startDate = dayString(start);
    final points =
        values.entries
            .where(
              (point) =>
                  point.key.compareTo(startDate) >= 0 &&
                  point.key.compareTo(endDate) <= 0,
            )
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    final plotted = points.map((point) => point.value);
    final low = minimum ?? (points.isEmpty ? 0 : plotted.reduce(math.min));
    final high = maximum ?? (points.isEmpty ? 1 : plotted.reduce(math.max));
    final scheme = Theme.of(context).colorScheme;
    String formatted(double value) =>
        '${localizedNumber(context, value, decimals: decimals)}${unit == null ? '' : ' $unit'}';

    return TrackingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 7,
                label: Text(tr(context, '7 Tage', '7 days')),
              ),
              ButtonSegment(
                value: 28,
                label: Text(tr(context, '28 Tage', '28 days')),
              ),
            ],
            selected: {days},
            onSelectionChanged: (selected) => onDays(selected.first),
          ),
          const SizedBox(height: 16),
          if (points.isEmpty)
            Text(
              tr(
                context,
                'Keine Werte in diesem Zeitraum.',
                'No values in this period.',
              ),
            )
          else ...[
            ExcludeSemantics(
              child: SizedBox(
                height: 90,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      mainAxisAlignment: low == high
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatted(high),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (low != high)
                          Text(
                            formatted(low),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CustomPaint(
                        painter: _TrendPainter(
                          points: [
                            for (final point in points)
                              Offset(
                                parseDay(point.key).difference(start).inDays /
                                    daySpan,
                                high > low
                                    ? (point.value - low) / (high - low)
                                    : .5,
                              ),
                          ],
                          foreground: scheme.primary,
                          rule: scheme.outlineVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(displayDate(context, startDate))),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    displayDate(context, endDate),
                    textAlign: TextAlign.end,
                  ),
                ),
              ],
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(tr(context, 'Verlaufswerte', 'Trend values')),
              children: [
                for (final point in points.reversed)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(displayDate(context, point.key)),
                    trailing: Text(formatted(point.value)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  const _TrendPainter({
    required this.points,
    required this.foreground,
    required this.rule,
  });

  final List<Offset> points;
  final Color foreground;
  final Color rule;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 5.0;
    final gridPaint = Paint()
      ..color = rule
      ..strokeWidth = 1;
    for (final fraction in [0.0, .5, 1.0]) {
      final y = padding + (size.height - 2 * padding) * fraction;
      canvas.drawLine(
        Offset(padding, y),
        Offset(size.width - padding, y),
        gridPaint,
      );
    }
    Offset place(Offset point) => Offset(
      padding + point.dx * (size.width - 2 * padding),
      padding + (1 - point.dy) * (size.height - 2 * padding),
    );

    final path = Path();
    for (final (index, point) in points.indexed) {
      final position = place(point);
      if (index == 0) {
        path.moveTo(position.dx, position.dy);
      } else {
        path.lineTo(position.dx, position.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = foreground
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke,
    );
    final dotPaint = Paint()..color = foreground;
    for (final point in points) {
      canvas.drawCircle(place(point), 3.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.foreground != foreground ||
      oldDelegate.rule != rule ||
      oldDelegate.points != points;
}
