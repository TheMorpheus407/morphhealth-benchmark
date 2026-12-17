import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/storage.dart';
import '../tracking/tracking.dart';
import 'common.dart';

Future<Uint8List> _encodePortable(Json doc) => Isolate.run(
  () => Uint8List.fromList(
    utf8.encode(const JsonEncoder.withIndent('  ').convert(doc)),
  ),
);

Future<Json> _decodePortable(Uint8List bytes) =>
    Isolate.run(() => parseDocument(jsonDecode(utf8.decode(bytes))));

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _busy = false;

  Future<void> _saveSettings(Json patch) =>
      _updateSetting(() => AppState.of(context).setSettings(patch));

  Future<void> _updateSetting(Future<void> Function() update) async {
    try {
      await update();
    } catch (_) {
      if (mounted) {
        message(
          context,
          tr(
            context,
            'Einstellung konnte nicht gespeichert werden.',
            'Could not save the setting.',
          ),
        );
      }
    }
  }

  Future<void> _run(
    Future<bool> Function() action,
    String success,
    String failure,
  ) async {
    setState(() => _busy = true);
    try {
      final completed = await action();
      if (completed && mounted) message(context, success);
    } catch (error) {
      if (!mounted) return;
      final reason =
          error is StorageException &&
              error.code == 'backup_authentication_failed'
          ? tr(
              context,
              'Die Passphrase stimmt nicht oder die Sicherung ist beschädigt.',
              'The passphrase is incorrect or the backup is damaged.',
            )
          : error is FormatException
          ? tr(
              context,
              'Das Dateiformat oder der Inhalt ist ungültig.',
              'The file format or contents are invalid.',
            )
          : failure;
      message(context, reason);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _passphrase({required bool creating}) => showDialog<String>(
    context: context,
    builder: (_) => _PassphraseDialog(creating: creating),
  );

  Future<void> _export(bool encrypted) async {
    final state = AppState.of(context);
    String? passphrase;
    if (encrypted) {
      passphrase = await _passphrase(creating: true);
      if (passphrase == null || !mounted) return;
    } else {
      final approved = await confirmAction(
        context,
        title: tr(context, 'Klartext exportieren?', 'Export plaintext?'),
        description: tr(
          context,
          'Die JSON-Datei enthält deine persönlichen Daten im Klartext. Wähle einen Speicherort, auf den du Zugriff kontrollierst.',
          'The JSON file contains your personal data in plaintext. Choose a location where you control access.',
        ),
        action: tr(context, 'Exportieren', 'Export'),
      );
      if (!approved || !mounted) return;
    }
    final doc = state.doc;
    final name =
        'morphhealth-${state.today}.${encrypted ? 'mhbackup' : 'json'}';
    await _run(
      () async {
        final bytes = encrypted
            ? await encryptBackup(doc, passphrase!)
            : await _encodePortable(doc);
        return await localChannel.invokeMethod<bool>('createDocument', {
              'bytes': bytes,
              'name': name,
              'mime': encrypted
                  ? 'application/octet-stream'
                  : 'application/json',
            }) ??
            false;
      },
      tr(context, 'Datei gespeichert.', 'File saved.'),
      tr(
        context,
        'Die Datei konnte nicht gespeichert werden.',
        'The file could not be saved.',
      ),
    );
  }

  Future<void> _import(bool encrypted) async {
    final state = AppState.of(context);
    await _run(
      () async {
        final bytes = await localChannel.invokeMethod<Uint8List>(
          'openDocument',
        );
        if (bytes == null || !mounted) return false;
        Json doc;
        if (encrypted) {
          final passphrase = await _passphrase(creating: false);
          if (passphrase == null || !mounted) return false;
          doc = await decryptBackup(bytes, passphrase);
        } else {
          doc = await _decodePortable(bytes);
        }
        if (!mounted) return false;
        final count = [
          'entries',
          'drinks',
          'periods',
          'weights',
          'symptoms',
        ].fold<int>(0, (count, section) => count + rowsOf(doc, section).length);
        final approved = await confirmAction(
          context,
          title: tr(context, 'Datenbestand ersetzen?', 'Replace local data?'),
          description: tr(
            context,
            'Die Datei enthält $count Tagebucheinträge. Der Import ersetzt alle lokalen Einträge, Lebensmittel und Einstellungen.',
            'The file contains $count diary records. Import replaces all local records, foods and settings.',
          ),
          action: encrypted
              ? tr(context, 'Wiederherstellen', 'Restore')
              : tr(context, 'Importieren', 'Import'),
          destructive: true,
        );
        if (!approved || !mounted) return false;
        await state.replace(doc);
        return true;
      },
      tr(context, 'Daten übernommen.', 'Data imported.'),
      tr(
        context,
        'Die Datei konnte nicht übernommen werden.',
        'The file could not be imported.',
      ),
    );
  }

  Future<void> _erase() async {
    final state = AppState.of(context);
    final approved = await confirmAction(
      context,
      title: tr(context, 'Alle Daten löschen?', 'Delete all data?'),
      description: tr(
        context,
        'Alle lokalen Tagebucheinträge, Lebensmittel, Favoriten und Einstellungen werden gelöscht. Bereits gespeicherte Exporte bleiben an ihrem Speicherort.',
        'All local diary records, foods, favourites and settings will be deleted. Existing exports remain at their saved locations.',
      ),
      action: tr(context, 'Alles löschen', 'Delete everything'),
      destructive: true,
    );
    if (!approved || !mounted) return;
    await _run(
      () async {
        await state.replace(emptyDocument());
        state.setDate(state.today);
        return true;
      },
      tr(context, 'Datenbestand gelöscht.', 'Local data deleted.'),
      tr(
        context,
        'Der Datenbestand konnte nicht gelöscht werden.',
        'The local data could not be deleted.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final settings = state.settings;
    final visible = settings['show'] as Json;
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Einstellungen', 'Settings'))),
      body: Column(
        children: [
          if (_busy)
            LinearProgressIndicator(
              semanticsLabel: tr(
                context,
                'Vorgang läuft',
                'Operation in progress',
              ),
            ),
          Expanded(
            child: ListView(
              padding: pagePadding.add(
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              ),
              children: [
                SectionHeading(title: tr(context, 'Darstellung', 'Display')),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.language),
                        title: Text(tr(context, 'Sprache', 'Language')),
                        trailing: DropdownButton<String>(
                          value: settings['language'] as String,
                          onChanged: _busy
                              ? null
                              : (value) => _saveSettings({'language': value}),
                          items: const [
                            DropdownMenuItem(
                              value: 'de',
                              child: Text('Deutsch'),
                            ),
                            DropdownMenuItem(
                              value: 'en',
                              child: Text('English'),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: const Icon(Icons.monitor_weight_outlined),
                        title: Text(
                          tr(context, 'Gewichtseinheit', 'Weight unit'),
                        ),
                        trailing: DropdownButton<String>(
                          value: settings['weightUnit'] as String,
                          onChanged: _busy
                              ? null
                              : (value) => _saveSettings({'weightUnit': value}),
                          items: const [
                            DropdownMenuItem(value: 'kg', child: Text('kg')),
                            DropdownMenuItem(value: 'lb', child: Text('lb')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeading(
                  title: tr(
                    context,
                    'Bereiche in der Übersicht',
                    'Overview sections',
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (final area in areas)
                        SwitchListTile(
                          secondary: Icon(area.icon),
                          title: Text(area.title(context)),
                          value: visible[area.key] == true,
                          onChanged: _busy
                              ? null
                              : (value) => _updateSetting(
                                  () =>
                                      state.setAreaVisibility(area.key, value),
                                ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeading(title: tr(context, 'Tagebuch', 'Diary')),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        secondary: const Icon(Icons.public),
                        title: Text(
                          tr(
                            context,
                            'Online-Lebensmittelsuche',
                            'Online food search',
                          ),
                        ),
                        subtitle: Text(
                          tr(
                            context,
                            'Suchbegriffe und Barcodes werden bei der Suche an Open Food Facts gesendet.',
                            'Search terms and barcodes are sent to Open Food Facts when you search.',
                          ),
                        ),
                        value: settings['onlineFood'] == true,
                        onChanged: _busy
                            ? null
                            : (value) => _saveSettings({'onlineFood': value}),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: const Icon(Icons.event_available_outlined),
                        title: Text(
                          tr(context, 'Zykluseinschätzung', 'Cycle estimate'),
                        ),
                        subtitle: Text(
                          tr(
                            context,
                            'Beginn anhand deiner aufgezeichneten Perioden schätzen.',
                            'Estimate the next start from your recorded periods.',
                          ),
                        ),
                        value: settings['showForecast'] == true,
                        onChanged: _busy
                            ? null
                            : (value) => _saveSettings({'showForecast': value}),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _SettingAction(
                        icon: Icons.flag_outlined,
                        label: tr(
                          context,
                          'Ernährungsziele',
                          'Nutrition goals',
                        ),
                        action: _busy
                            ? null
                            : () => openNutritionGoals(context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeading(
                  title: tr(context, 'Daten und Sicherung', 'Data and backup'),
                  subtitle: tr(
                    context,
                    'Die Daten liegen verschlüsselt auf diesem Gerät.',
                    'Your data is encrypted on this device.',
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      _SettingAction(
                        icon: Icons.lock_outline,
                        label: tr(
                          context,
                          'Verschlüsselte Sicherung erstellen',
                          'Create encrypted backup',
                        ),
                        action: _busy ? null : () => _export(true),
                      ),
                      _SettingAction(
                        icon: Icons.restore,
                        label: tr(
                          context,
                          'Sicherung wiederherstellen',
                          'Restore encrypted backup',
                        ),
                        action: _busy ? null : () => _import(true),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _SettingAction(
                        icon: Icons.file_upload_outlined,
                        label: tr(context, 'JSON exportieren', 'Export JSON'),
                        action: _busy ? null : () => _export(false),
                      ),
                      _SettingAction(
                        icon: Icons.file_download_outlined,
                        label: tr(context, 'JSON importieren', 'Import JSON'),
                        action: _busy ? null : () => _import(false),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      _SettingAction(
                        icon: Icons.delete_outline,
                        label: tr(
                          context,
                          'Alle lokalen Daten löschen',
                          'Delete all local data',
                        ),
                        action: _busy ? null : _erase,
                        destructive: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingAction extends StatelessWidget {
  const _SettingAction({
    required this.icon,
    required this.label,
    required this.action,
    this.destructive = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? action;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label, style: TextStyle(color: color)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      enabled: action != null,
      onTap: action,
    );
  }
}

class _PassphraseDialog extends StatefulWidget {
  const _PassphraseDialog({required this.creating});
  final bool creating;

  @override
  State<_PassphraseDialog> createState() => _PassphraseDialogState();
}

class _PassphraseDialogState extends State<_PassphraseDialog> {
  final _form = GlobalKey<FormState>();
  final _passphrase = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _passphrase.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.creating
            ? tr(context, 'Passphrase wählen', 'Choose a passphrase')
            : tr(context, 'Passphrase eingeben', 'Enter passphrase'),
      ),
      scrollable: true,
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.creating) ...[
              Text(
                tr(
                  context,
                  'Die Passphrase wird zum Wiederherstellen benötigt. Bewahre sie an einem sicheren Ort auf.',
                  'You will need this passphrase to restore the backup. Keep it somewhere safe.',
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _passphrase,
              obscureText: _obscure,
              autofocus: true,
              maxLength: 1024,
              enableSuggestions: false,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: tr(context, 'Passphrase', 'Passphrase'),
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? tr(context, 'Passphrase anzeigen', 'Show passphrase')
                      : tr(context, 'Passphrase verbergen', 'Hide passphrase'),
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) => (value ?? '').isEmpty
                  ? tr(
                      context,
                      'Gib eine Passphrase ein.',
                      'Enter a passphrase.',
                    )
                  : widget.creating && value!.length < 8
                  ? tr(
                      context,
                      'Verwende mindestens 8 Zeichen.',
                      'Use at least 8 characters.',
                    )
                  : null,
              onFieldSubmitted: widget.creating ? null : (_) => _submit(),
            ),
            if (widget.creating) ...[
              const SizedBox(height: 12),
              TextFormField(
                obscureText: _obscure,
                enableSuggestions: false,
                autocorrect: false,
                maxLength: 1024,
                decoration: InputDecoration(
                  labelText: tr(
                    context,
                    'Passphrase wiederholen',
                    'Repeat passphrase',
                  ),
                  counterText: '',
                ),
                validator: (value) => value != _passphrase.text
                    ? tr(
                        context,
                        'Passphrasen stimmen nicht überein.',
                        'Passphrases do not match.',
                      )
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr(context, 'Abbrechen', 'Cancel')),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(tr(context, 'Weiter', 'Continue')),
        ),
      ],
    );
  }
}
