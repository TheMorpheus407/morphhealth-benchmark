import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/store.dart';
import 'shared.dart';

const _channel = MethodChannel('de.themorpheus.morphhealth/vault');

Map<String, dynamic> _parseDocument(String json) {
  final value = jsonDecode(json);
  if (value is! Map<String, dynamic>) throw const FormatException('document');
  validateDocument(value);
  return value;
}

String _encodeDocument(Map<String, dynamic> doc) {
  validateDocument(doc);
  return jsonEncode(doc);
}

class AndroidVault {
  static Future<Map<String, dynamic>> load() async {
    final json = await _channel.invokeMethod<String>('load');
    return json == null ? emptyDocument() : await compute(_parseDocument, json);
  }

  static Future<void> save(Map<String, dynamic> doc) async {
    final data = await compute(_encodeDocument, doc);
    await _channel.invokeMethod<void>('save', {'document': data});
  }
}

enum _Action { backup, restore, exportJson, importJson, erase }

class DataTools extends StatefulWidget {
  const DataTools({super.key});
  @override
  State<DataTools> createState() => _DataToolsState();
}

class _DataToolsState extends State<DataTools> {
  bool _busy = false;

  Future<bool> _confirm(
    String title,
    String message,
    String action,
    String cancel,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _run(_Action action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final model = AppModel.of(context);
    final t = model.t;
    final cancel = t('Abbrechen', 'Cancel');
    final backup = action == _Action.backup || action == _Action.restore;
    final write = action == _Action.backup || action == _Action.exportJson;
    try {
      String? phrase;
      if (backup) {
        phrase = await showDialog<String>(
          context: context,
          builder: (_) => _PhraseDialog(creating: write, en: model.en),
        );
        if (phrase == null || !mounted) return;
      }
      if (action == _Action.erase) {
        if (!await _confirm(
          t('Alle lokalen Daten löschen?', 'Erase all local data?'),
          t(
            'Alle Einträge, Lebensmittel und Einstellungen auf diesem Gerät werden gelöscht. Das lässt sich nur mit einer eigenen Sicherung rückgängig machen.',
            'This erases all records, foods and settings on this device. Recovery requires a separate backup.',
          ),
          t('Alles löschen', 'Erase everything'),
          cancel,
        )) {
          return;
        }
        await model.replace(emptyDocument());
      } else if (write) {
        if (!backup &&
            !await _confirm(
              t(
                'Unverschlüsselte Datei erstellen?',
                'Create an unencrypted file?',
              ),
              t(
                'Die JSON-Datei enthält dein vollständiges Tagebuch im Klartext. Jeder mit Dateizugriff kann es lesen.',
                'The JSON file contains your entire journal in plain text. Anyone with file access can read it.',
              ),
              t('Datei wählen', 'Choose file'),
              cancel,
            )) {
          return;
        }
        final result = await _channel.invokeMethod<bool>('createDocument', {
          'backup': backup,
          'phrase': phrase,
          'document': await compute(jsonEncode, model.doc),
        });
        if (result != true) return;
      } else {
        final input = await _channel.invokeMethod<String>('openDocument', {
          'backup': backup,
          'phrase': phrase,
        });
        if (input == null || !mounted) return;
        final replacement = await compute(_parseDocument, input);
        final count = recordCounts(replacement).values.fold(0, (a, b) => a + b);
        if (!mounted ||
            !await _confirm(
              t('Tagebuch ersetzen?', 'Replace journal?'),
              t(
                'Die Datei enthält $count Datensätze. Ihre Daten und Einstellungen ersetzen das gesamte lokale Tagebuch.',
                'The file contains $count records. Its data and settings will replace your entire local journal.',
              ),
              t('Ersetzen', 'Replace'),
              cancel,
            )) {
          return;
        }
        await model.replace(replacement);
      }
      if (!mounted) return;
      final message = switch (action) {
        _Action.erase => t('Lokale Daten gelöscht.', 'Local data erased.'),
        _Action.exportJson ||
        _Action.backup => t('Datei gespeichert.', 'File saved.'),
        _Action.importJson ||
        _Action.restore => t('Tagebuch übernommen.', 'Journal restored.'),
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (!mounted) return;
      final message = backup && !write
          ? t(
              'Die Wiederherstellung ist fehlgeschlagen. Prüfe Passphrase und Sicherungsdatei.',
              'Restoration failed. Check the passphrase and backup file.',
            )
          : t(
              'Dateivorgang fehlgeschlagen. Prüfe Format, Dateizugriff und freien Speicherplatz.',
              'File operation failed. Check the format, access and available storage.',
            );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppModel.of(context).t;
    Widget item(_Action action, IconData icon, String title, String subtitle) =>
        ListTile(
          enabled: !_busy,
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(subtitle),
          onTap: () => _run(action),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_busy) const LinearProgressIndicator(),
        item(
          _Action.backup,
          Icons.lock_outline,
          t('Sicherung erstellen', 'Create backup'),
          t(
            'Gesamtes Tagebuch mit Passphrase sichern',
            'Protect the entire journal with a passphrase',
          ),
        ),
        item(
          _Action.restore,
          Icons.restore,
          t('Sicherung wiederherstellen', 'Restore backup'),
          t('Verschlüsselte .mhb-Datei öffnen', 'Open an encrypted .mhb file'),
        ),
        item(
          _Action.exportJson,
          Icons.file_download_outlined,
          t('JSON exportieren', 'Export JSON'),
          t('Maschinenlesbare Klartextdatei', 'Machine-readable plain text'),
        ),
        item(
          _Action.importJson,
          Icons.file_upload_outlined,
          t('JSON importieren', 'Import JSON'),
          t(
            'Tagebuch aus einer JSON-Datei übernehmen',
            'Replace journal from a JSON file',
          ),
        ),
        const Divider(),
        item(
          _Action.erase,
          Icons.delete_outline,
          t('Alle Daten löschen', 'Erase all data'),
          t(
            'Tagebuch und Einstellungen zurücksetzen',
            'Reset journal and settings',
          ),
        ),
      ],
    );
  }
}

class _PhraseDialog extends StatefulWidget {
  final bool en;
  final bool creating;
  const _PhraseDialog({required this.en, required this.creating});
  @override
  State<_PhraseDialog> createState() => _PhraseDialogState();
}

class _PhraseDialogState extends State<_PhraseDialog> {
  final first = TextEditingController(), second = TextEditingController();
  String? error;
  bool hidden = true;
  String t(String de, String en) => widget.en ? en : de;

  @override
  void dispose() {
    first.dispose();
    second.dispose();
    super.dispose();
  }

  void _submit() {
    if (first.text.isEmpty || widget.creating && first.text.runes.length < 8) {
      setState(
        () => error = widget.creating
            ? t(
                'Mindestens 8 Zeichen eingeben.',
                'Enter at least 8 characters.',
              )
            : t('Passphrase eingeben.', 'Enter your passphrase.'),
      );
    } else if (widget.creating && first.text != second.text) {
      setState(
        () => error = t(
          'Die Passphrasen stimmen nicht überein.',
          'The passphrases do not match.',
        ),
      );
    } else {
      Navigator.pop(context, first.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.creating
            ? t('Sicherung schützen', 'Protect backup')
            : t('Sicherung entsperren', 'Unlock backup'),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.creating)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                t(
                  'Bewahre deine Passphrase getrennt von der Datei auf. Sie wird zur Wiederherstellung benötigt.',
                  'Keep your passphrase separately from the file. You will need it to restore this backup.',
                ),
              ),
            ),
          TextField(
            controller: first,
            autofocus: true,
            obscureText: hidden,
            enableSuggestions: false,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: t('Passphrase', 'Passphrase'),
              suffixIcon: IconButton(
                tooltip: hidden
                    ? t('Anzeigen', 'Show')
                    : t('Verbergen', 'Hide'),
                icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => hidden = !hidden),
              ),
            ),
            onSubmitted: widget.creating
                ? (_) => FocusScope.of(context).nextFocus()
                : (_) => _submit(),
          ),
          if (widget.creating)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextField(
                controller: second,
                obscureText: hidden,
                enableSuggestions: false,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: t('Passphrase wiederholen', 'Repeat passphrase'),
                ),
                onSubmitted: (_) => _submit(),
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Abbrechen', 'Cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(t('Datei wählen', 'Choose file')),
        ),
      ],
    );
  }
}
