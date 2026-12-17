import 'package:flutter/material.dart';

import '../../core/models/local_date.dart';
import '../../l10n/app_localizations.dart';

/// Compact, accessible date selector with prev/next arrows, calendar picker,
/// and quick return to today.
class DateStrip extends StatelessWidget {
  const DateStrip({
    super.key,
    required this.selectedDate,
    required this.today,
    required this.onDateChanged,
    this.trailing,
  });

  final LocalDate selectedDate;
  final LocalDate today;
  final ValueChanged<LocalDate> onDateChanged;
  final Widget? trailing;

  Future<void> _pickDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.toLocalDateTime(),
      firstDate: DateTime(1990),
      lastDate: DateTime(today.year + 2, 12, 31),
    );
    if (picked != null) {
      onDateChanged(LocalDate.fromDateTime(picked));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isToday = selectedDate == today;
    final isYesterday = selectedDate == today.subtractDays(1);
    final label = isToday
        ? '${l10n.today} · ${l10n.formatDate(selectedDate)}'
        : isYesterday
            ? '${l10n.yesterday} · ${l10n.formatDate(selectedDate)}'
            : l10n.formatDate(selectedDate);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: l10n.t('Vorheriger Tag', 'Previous day'),
              onPressed: () => onDateChanged(selectedDate.subtractDays(1)),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => _pickDate(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.calendar_today_outlined, size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded),
              tooltip: l10n.t('Nächster Tag', 'Next day'),
              onPressed: () => onDateChanged(selectedDate.addDays(1)),
            ),
            if (!isToday)
              TextButton(
                onPressed: () => onDateChanged(today),
                child: Text(l10n.today),
              ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
