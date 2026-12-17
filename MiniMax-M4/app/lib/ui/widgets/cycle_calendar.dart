import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';

/// Monatskalender des Periodentrackers.
class CycleCalendar extends StatelessWidget {
  const CycleCalendar({
    super.key,
    required this.month,
    required this.days,
    required this.selected,
    required this.onSelected,
    required this.accent,
  });

  final LocalDate month;
  final List<CycleDayInfo> days;
  final LocalDate selected;
  final ValueChanged<LocalDate> onSelected;
  final Color accent;

  Widget _cell(BuildContext context, CycleDayInfo info) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isSelected = info.date == selected;
    final states = <String>[
      if (info.inPeriod) l10n.cycleStatePeriod,
      if (info.flow != null) Labels.flow(l10n, info.flow!),
      if (info.isPredictedWindow) l10n.cycleStateWindow,
      if (info.isExpectedStart) l10n.cycleStateExpected,
    ];
    if (states.isEmpty) states.add(l10n.cycleStateNone);
    final label = l10n.cycleCalendarDayLabel(
      Fmt.date(context, info.date),
      states.join(', '),
    );
    Color background = Colors.transparent;
    Color foreground = scheme.onSurface;
    BoxBorder? border;
    if (info.inPeriod) {
      background = accent;
      foreground = ThemeData.estimateBrightnessForColor(accent) ==
              Brightness.dark
          ? Colors.white
          : Colors.black87;
    } else if (info.isPredictedWindow) {
      background = accent.withValues(alpha: 0.14);
      border = Border.all(color: accent, width: 1);
    }
    if (isSelected) {
      border = Border.all(color: scheme.primary, width: 2.5);
    }
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => onSelected(info.date),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(10),
                border: border,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Text(
                    info.date.day.toString(),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight:
                          info.isToday ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  if (info.flow != null)
                    Positioned(
                      bottom: 3,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List<Widget>.generate(
                          info.flow!.level + 1,
                          (index) => Container(
                            width: 4,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: foreground,
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (info.isExpectedStart)
                    Positioned(
                      bottom: 2,
                      child: Icon(Icons.star, size: 10, color: foreground),
                    ),
                  if (info.isToday)
                    Positioned(
                      top: 3,
                      right: 4,
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: foreground,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _legendItem(BuildContext context, Widget marker, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        marker,
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final leading = month.firstOfMonth.weekday - 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: List<Widget>.generate(7, (index) {
            return Expanded(
              child: Center(
                child: Text(
                  Fmt.weekdayShort(context, index + 1),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 0.92,
          children: <Widget>[
            for (var index = 0; index < leading; index++)
              const SizedBox.shrink(),
            ...days.map((info) => _cell(context, info)),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: <Widget>[
            _legendItem(
              context,
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              l10n.cycleLegendPeriod,
            ),
            _legendItem(
              context,
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  border: Border.all(color: accent),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              l10n.cycleLegendWindow,
            ),
            _legendItem(
              context,
              const Icon(Icons.star, size: 14),
              l10n.cycleLegendExpected,
            ),
            _legendItem(
              context,
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              l10n.cycleLegendToday,
            ),
          ],
        ),
      ],
    );
  }
}
