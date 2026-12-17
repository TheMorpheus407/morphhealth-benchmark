import 'dart:async';

import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../errors.dart';
import '../format.dart';

/// Karte mit Titel, optionalem Untertitel und Aktion.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    this.icon,
    this.accent,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 16),
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? trailing;
  final IconData? icon;
  final Color? accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = accent ?? theme.colorScheme.primary;
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _header(theme, color),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }

  /// Kopfzeile aus Symbol, Titel, Untertitel und Aktion.
  ///
  /// Der Titel erhält höchstens rund 60 % der Breite, wenn eine Aktion
  /// vorhanden ist. Passt die Aktion daneben nicht mehr in die Zeile, rutscht
  /// sie in eine eigene Zeile. So bleibt die Karte auch bei großen
  /// Schriftgrößen und langen Beschriftungen lesbar.
  Widget _header(ThemeData theme, Color color) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        if (subtitle != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
    final iconWidth = icon == null ? 0.0 : 28.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth - iconWidth;
        final titleMax = trailing == null ? available : available * 0.62;
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: titleMax),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: 20, color: color),
                    const SizedBox(width: 8),
                  ],
                  Flexible(child: titleBlock),
                ],
              ),
            ),
            ?trailing,
          ],
        );
      },
    );
  }
}

/// Hinweis für leere Bereiche.
class EmptyHint extends StatelessWidget {
  const EmptyHint({
    super.key,
    required this.text,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String text;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 32, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...<Widget>[
            const SizedBox(height: 8),
            action!,
          ],
        ],
      ),
    );
  }
}

/// Zeile mit Bezeichnung und Wert.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow({
    super.key,
    required this.label,
    required this.value,
    this.valueStyle,
  });

  final String label;
  final String value;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: valueStyle ?? theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tag navigation: vorheriger Tag, Datum, nächster Tag, Kalender und „Heute“.
class DateNavigator extends StatelessWidget {
  const DateNavigator({
    super.key,
    required this.date,
    required this.today,
    required this.onChanged,
  });

  final LocalDate date;
  final LocalDate today;
  final ValueChanged<LocalDate> onChanged;

  Future<void> _pick(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: date.localMidnight,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: AppLocalizations.of(context).commonPickDate,
    );
    if (picked != null) {
      onChanged(LocalDate.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final relative = Fmt.relativeDay(
      context,
      date,
      today,
      todayLabel: l10n.commonToday,
      yesterdayLabel: l10n.commonYesterday,
      tomorrowLabel: l10n.commonTomorrow,
    );
    final isToday = date == today;
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: l10n.commonPreviousDay,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(date.addDays(-1)),
        ),
        Expanded(
          child: Semantics(
            button: true,
            label: l10n.commonPickDate,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pick(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      relative,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      isToday
                          ? Fmt.date(context, date)
                          : Fmt.shortDate(context, date),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.commonNextDay,
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(date.addDays(1)),
        ),
        if (!isToday)
          TextButton(
            onPressed: () => onChanged(today),
            child: Text(l10n.commonToday),
          ),
      ],
    );
  }
}

/// Monatsnavigation für Kalenderansichten.
class MonthNavigator extends StatelessWidget {
  const MonthNavigator({
    super.key,
    required this.month,
    required this.onChanged,
  });

  final LocalDate month;
  final ValueChanged<LocalDate> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        IconButton(
          tooltip: l10n.cycleMonthPrevious,
          icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(month.firstOfMonth.addMonths(-1)),
        ),
        Expanded(
          child: Text(
            Fmt.month(context, month),
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        IconButton(
          tooltip: l10n.cycleMonthNext,
          icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(month.firstOfMonth.addMonths(1)),
        ),
      ],
    );
  }
}

/// Fortschrittsanzeige für ein freiwilliges Ziel.
class GoalBar extends StatelessWidget {
  const GoalBar({
    super.key,
    required this.label,
    required this.valueText,
    required this.progress,
    this.goalText,
    this.color,
  });

  final String label;
  final String valueText;
  final String? goalText;
  final double progress;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasGoal = goalText != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(label, style: theme.textTheme.bodyMedium),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                child: Text(
                  hasGoal ? '$valueText / ${goalText!}' : valueText,
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (hasGoal) ...<Widget>[
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: color ?? theme.colorScheme.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Zehnstufige Anzeige einer Intensität.
class IntensityBar extends StatelessWidget {
  const IntensityBar({
    super.key,
    required this.value,
    this.max = 10,
    this.color,
  });

  final int value;
  final int max;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = color ?? theme.colorScheme.primary;
    return Semantics(
      label: AppLocalizations.of(context).symptomIntensityLabel(value.toString()),
      child: ExcludeSemantics(
        child: Row(
          children: List<Widget>.generate(max, (index) {
            return Expanded(
              child: Container(
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: index < value
                      ? fill
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Bestätigungsdialog. Gibt true zurück, wenn bestätigt wurde.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final l10n = AppLocalizations.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final scheme = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Fehlerdialog mit verständlicher Meldung und technischen Einzelheiten.
Future<void> showErrorDialog(BuildContext context, Object error) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(l10n.commonError),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(describeError(dialogContext, error)),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text(
                l10n.errorDetails,
                style: Theme.of(dialogContext).textTheme.labelLarge,
              ),
              children: <Widget>[
                Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    errorDetails(error),
                    style: Theme.of(dialogContext).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.commonOk),
          ),
        ],
      );
    },
  );
}

/// Kurze Rückmeldung am unteren Bildschirmrand.
void showAppSnackBar(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Führt eine längere Aktion mit blockierendem Fortschrittsdialog aus.
Future<T> runWithProgress<T>(
  BuildContext context,
  String label,
  Future<T> Function() action,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  unawaited(
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(label),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  try {
    return await action();
  } finally {
    if (navigator.canPop()) {
      navigator.pop();
    }
  }
}

/// Führt eine Speicheraktion aus, meldet Erfolg oder zeigt den Fehler.
///
/// Gibt true zurück, wenn die Aktion erfolgreich war.
Future<bool> guardSave(
  BuildContext context,
  Future<void> Function() action, {
  required String successMessage,
}) async {
  try {
    await action();
    if (!context.mounted) return true;
    showAppSnackBar(context, successMessage);
    return true;
  } catch (error) {
    if (!context.mounted) return false;
    await showErrorDialog(context, error);
    return false;
  }
}

/// Auswahl eines Datums; gibt null bei Abbruch zurück.
Future<LocalDate?> pickDate(BuildContext context, LocalDate initial) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: initial.localMidnight,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
    helpText: AppLocalizations.of(context).commonPickDate,
  );
  return picked == null ? null : LocalDate.fromDateTime(picked);
}

/// Auswahl einer Uhrzeit; gibt null bei Abbruch zurück.
Future<String?> pickTime(BuildContext context, String? initial) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: parseTimeOfDay(initial) ?? const TimeOfDay(hour: 12, minute: 0),
    helpText: AppLocalizations.of(context).commonPickTime,
  );
  return picked == null ? null : formatTimeOfDay(picked);
}
