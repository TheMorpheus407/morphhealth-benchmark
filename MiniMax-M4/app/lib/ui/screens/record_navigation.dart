import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../widgets/common.dart';
import 'entry_editor_screen.dart';
import 'hydration_editors.dart';
import 'period_editor_screen.dart';
import 'symptom_editor_screen.dart';
import 'weight_editor_screen.dart';

/// Öffnet den passenden Bearbeitungsbildschirm für einen Datensatz.
///
/// Wird von der Historie und vom Tagesdetail verwendet.
Future<void> openRecordEditor(
  BuildContext context,
  AppController controller,
  Record record,
) async {
  final navigator = Navigator.of(context);
  switch (record) {
    case DiaryEntry():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => EntryEditorScreen(
            controller: controller,
            date: record.date,
            entry: record,
          ),
        ),
      );
    case WaterLog():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => WaterEditorScreen(
            controller: controller,
            date: record.date,
            log: record,
          ),
        ),
      );
    case CaffeineLog():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => CaffeineEditorScreen(
            controller: controller,
            date: record.date,
            log: record,
          ),
        ),
      );
    case WeightEntry():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => WeightEditorScreen(
            controller: controller,
            date: record.date,
            entry: record,
          ),
        ),
      );
    case SymptomEntry():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => SymptomEditorScreen(
            controller: controller,
            date: record.date,
            entry: record,
          ),
        ),
      );
    case Period():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => PeriodEditorScreen(controller: controller, period: record),
        ),
      );
    case BleedingDay():
      await navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => BleedingEditorScreen(
            controller: controller,
            date: record.date,
          ),
        ),
      );
    default:
      return;
  }
}

/// Erfasst einen bereits protokollierten Verzehreintrag erneut.
///
/// Ziel ist der ausgewählte Tag, sofern kein Datum übergeben wird. Der
/// Bestätigungsdialog nennt das Zieldatum ausdrücklich. Gibt true zurück,
/// wenn der Eintrag übernommen wurde.
Future<bool> repeatDiaryEntry(
  BuildContext context,
  AppController controller,
  DiaryEntry entry, {
  LocalDate? date,
}) async {
  final l10n = AppLocalizations.of(context);
  final target = date ?? controller.selectedDate;
  final targetText = Fmt.date(context, target);
  final confirmed = await showConfirmDialog(
    context,
    title: l10n.nutritionEntryRepeatTitle,
    message: l10n.nutritionEntryRepeatMessage(targetText),
    confirmLabel: l10n.nutritionEntryRepeat,
  );
  if (!confirmed || !context.mounted) return false;
  return guardSave(
    context,
    () => controller.app.nutrition.repeatEntry(entry.id, date: target),
    successMessage: l10n.nutritionEntryRepeatDone(targetText),
  );
}
