import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import 'common.dart';

/// Auswahlfeld für ein Datum.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final LocalDate value;
  final ValueChanged<LocalDate> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.calendar_today_outlined),
      title: Text(label),
      subtitle: Text(Fmt.dateWithWeekday(context, value)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final picked = await pickDate(context, value);
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Auswahlfeld für eine optionale Uhrzeit.
class TimeField extends StatelessWidget {
  const TimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.schedule_outlined),
      title: Text(label),
      subtitle: Text(value ?? l10n.commonTimeNone),
      trailing: value == null
          ? const Icon(Icons.chevron_right)
          : IconButton(
              tooltip: l10n.commonClear,
              icon: const Icon(Icons.clear),
              onPressed: () => onChanged(null),
            ),
      onTap: () async {
        final picked = await pickTime(context, value);
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Mehrzeiliges Notizfeld.
class NoteField extends StatelessWidget {
  const NoteField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        minLines: 2,
        maxLines: 5,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: true,
        ),
      ),
    );
  }
}

/// Beschriftete Abschnittsüberschrift innerhalb eines Formulars.
class FormSectionTitle extends StatelessWidget {
  const FormSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
