import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../widgets/common.dart';

/// Exportiert den gesamten Datenbestand als JSON-Datei.
Future<void> exportData(BuildContext context, AppController controller) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showConfirmDialog(
    context,
    title: l10n.dataExportTitle,
    message: l10n.dataExportConfirm,
    confirmLabel: l10n.dataExportAction,
  );
  if (!confirmed || !context.mounted) return;
  try {
    final json = await runWithProgress(
      context,
      l10n.dataExportWorking,
      () async => controller.exportJson(),
    );
    if (!context.mounted) return;
    final saved = await controller.platform.writeDocument(
      fileName: 'morphhealth-export-${controller.today.toIso()}.json',
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(json)),
    );
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      saved == null ? l10n.dataExportCancelled : l10n.dataExportDone(saved.name),
    );
  } catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error);
    }
  }
}

/// Übernimmt ein Exportdokument als Ersatz des lokalen Bestands.
Future<void> importData(BuildContext context, AppController controller) async {
  final l10n = AppLocalizations.of(context);
  try {
    final picked = await controller.platform.readDocument(
      mimeTypes: const <String>['application/json', 'text/plain', '*/*'],
    );
    if (picked == null) {
      if (context.mounted) showAppSnackBar(context, l10n.dataImportCancelled);
      return;
    }
    if (!context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: l10n.dataImportTitle,
      message: '${l10n.dataImportSelected(picked.name)}\n\n${l10n.dataImportConfirm}',
      confirmLabel: l10n.dataImportReplace,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    final report = await runWithProgress(
      context,
      l10n.dataImportWorking,
      () => controller.importJson(picked.text),
    );
    if (!context.mounted) return;
    await _showReport(context, report);
  } catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error);
    }
  }
}

/// Erzeugt eine verschlüsselte, passphrasengeschützte Sicherung.
Future<void> createBackup(BuildContext context, AppController controller) async {
  final l10n = AppLocalizations.of(context);
  final passphrase = await _askPassphrase(
    context,
    title: l10n.dataBackupTitle,
    hint: l10n.dataBackupPassphraseHint,
    label: l10n.dataBackupPassphrase,
    confirmLabel: l10n.dataBackupAction,
    requireRepeat: true,
  );
  if (passphrase == null || !context.mounted) return;
  try {
    final envelope = await runWithProgress(
      context,
      l10n.dataBackupWorking,
      () => controller.createBackup(passphrase),
    );
    if (!context.mounted) return;
    final saved = await controller.platform.writeDocument(
      fileName: 'morphhealth-backup-${controller.today.toIso()}.mhbak',
      mimeType: 'application/json',
      bytes: Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
    );
    if (!context.mounted) return;
    showAppSnackBar(
      context,
      saved == null ? l10n.dataBackupCancelled : l10n.dataBackupDone(saved.name),
    );
  } catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error);
    }
  }
}

/// Stellt eine verschlüsselte Sicherung wieder her.
Future<void> restoreBackup(BuildContext context, AppController controller) async {
  final l10n = AppLocalizations.of(context);
  try {
    final picked = await controller.platform.readDocument(
      mimeTypes: const <String>[
        'application/json',
        'application/octet-stream',
        '*/*',
      ],
    );
    if (picked == null) {
      if (context.mounted) showAppSnackBar(context, l10n.dataRestoreCancelled);
      return;
    }
    Object? decoded;
    try {
      decoded = jsonDecode(picked.text);
    } catch (_) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Die Datei enthält kein gültiges JSON.',
      );
    }
    final envelope = readMap(decoded);
    if (envelope == null) {
      throw MorphHealthException(
        ErrorCodes.backupInvalid,
        'Die Datei enthält kein JSON-Objekt.',
      );
    }
    if (!context.mounted) return;
    final passphrase = await _askPassphrase(
      context,
      title: l10n.dataRestoreTitle,
      hint: l10n.dataRestoreConfirm,
      label: l10n.dataRestorePassphrase,
      confirmLabel: l10n.dataRestoreAction,
      requireRepeat: false,
    );
    if (passphrase == null || !context.mounted) return;
    final report = await runWithProgress(
      context,
      l10n.dataRestoreWorking,
      () => controller.restoreBackup(envelope: envelope, passphrase: passphrase),
    );
    if (!context.mounted) return;
    await _showReport(context, report, restored: true);
  } catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error);
    }
  }
}

/// Löscht den gesamten lokalen Datenbestand nach ausdrücklicher Bestätigung.
Future<void> deleteAllData(BuildContext context, AppController controller) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await _askDeleteConfirmation(context);
  if (!confirmed || !context.mounted) return;
  try {
    await runWithProgress(
      context,
      l10n.dataDeleteWorking,
      () => controller.deleteAllData(),
    );
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.dataDeleteDone);
  } catch (error) {
    if (context.mounted) {
      await showErrorDialog(context, error);
    }
  }
}

Future<String?> _askPassphrase(
  BuildContext context, {
  required String title,
  required String hint,
  required String label,
  required String confirmLabel,
  required bool requireRepeat,
}) {
  final l10n = AppLocalizations.of(context);
  final first = TextEditingController();
  final second = TextEditingController();
  String? error;
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (stateContext, setState) {
          return AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(hint),
                  const SizedBox(height: 12),
                  TextField(
                    controller: first,
                    obscureText: true,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: label,
                      errorText: error,
                    ),
                  ),
                  if (requireRepeat) ...<Widget>[
                    const SizedBox(height: 12),
                    TextField(
                      controller: second,
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: l10n.dataBackupPassphraseConfirm,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(stateContext).pop(),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () {
                  final value = first.text;
                  if (value.length < 8) {
                    setState(() => error = l10n.dataBackupPassphraseShort);
                    return;
                  }
                  if (requireRepeat && value != second.text) {
                    setState(() => error = l10n.dataBackupPassphraseMismatch);
                    return;
                  }
                  Navigator.of(stateContext).pop(value);
                },
                child: Text(confirmLabel),
              ),
            ],
          );
        },
      );
    },
  ).whenComplete(() {
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      first.dispose();
      second.dispose();
    });
  });
}

Future<bool> _askDeleteConfirmation(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  final word = l10n.dataDeleteWord;
  final text = TextEditingController();
  var enabled = false;
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (stateContext, setState) {
          final scheme = Theme.of(stateContext).colorScheme;
          return AlertDialog(
            title: Text(l10n.dataDeleteTitle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(l10n.dataDeleteWarning),
                  const SizedBox(height: 12),
                  Text(l10n.dataDeleteType(word)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: text,
                    autofocus: true,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (value) =>
                        setState(() => enabled = value.trim() == word),
                    decoration: InputDecoration(labelText: word),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(stateContext).pop(false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                onPressed: enabled
                    ? () => Navigator.of(stateContext).pop(true)
                    : null,
                child: Text(l10n.dataDeleteAction),
              ),
            ],
          );
        },
      );
    },
  ).whenComplete(() {
    Future<void>.delayed(const Duration(milliseconds: 600), text.dispose);
  }).then((value) => value ?? false);
}

Future<void> _showReport(
  BuildContext context,
  ImportReport report, {
  bool restored = false,
}) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(l10n.dataImportSummary),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                restored
                    ? l10n.dataRestoreDone(report.totalImported)
                    : l10n.dataImportDone(report.totalImported),
              ),
              if (report.totalRejected > 0)
                Text(l10n.dataImportRejected(report.totalRejected)),
              if (report.warnings.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(l10n.dataImportWarnings(report.warnings.length)),
                const SizedBox(height: 4),
                for (final warning in report.warnings.take(20))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text('• $warning', style: theme.textTheme.bodySmall),
                  ),
                if (report.warnings.length > 20) const Text('…'),
              ],
            ],
          ),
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
