import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/store.dart';
import 'app_state.dart';
import 'common.dart';

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController baseController =
      TextEditingController(text: widget.state.settings.foodBaseUrl);
  late final TextEditingController agentController =
      TextEditingController(text: widget.state.settings.foodUserAgent);

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l = state.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('settingsTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SectionCard(
            title: l.t('language'),
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'de', label: Text(l.t('german'))),
                  ButtonSegment(value: 'en', label: Text(l.t('english'))),
                ],
                selected: {state.settings.locale},
                onSelectionChanged: (value) =>
                    state.setLocale(value.first),
              ),
              const SizedBox(height: 8),
              Text(l.t('localeNote'), style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('units'),
            children: [
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'kg', label: Text('kg')),
                  ButtonSegment(value: 'lb', label: Text('lb')),
                ],
                selected: {state.settings.weightUnit},
                onSelectionChanged: (value) => state.updateSettings(
                  state.settings.copyWith(weightUnit: value.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('foodApi'),
            children: [
              TextField(
                controller: baseController,
                decoration: InputDecoration(labelText: l.t('foodBaseUrl')),
              ),
              TextField(
                controller: agentController,
                decoration: InputDecoration(labelText: l.t('foodUserAgent')),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => state.updateSettings(
                    state.settings.copyWith(
                      foodBaseUrl: baseController.text.trim(),
                      foodUserAgent: agentController.text.trim(),
                    ),
                  ),
                  icon: const Icon(Icons.save_outlined),
                  label: Text(l.t('save')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('data'),
            children: [
              Text(l.t('encryptionInfo')),
              const SizedBox(height: 8),
              Text(
                '${l.t('data')}: ${state.dataDirPath}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(
                '${l.t('keyFile')}: ${state.keyFilePath}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _export(context, state),
                icon: const Icon(Icons.download),
                label: Text(l.t('export')),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _import(context, state),
                icon: const Icon(Icons.upload),
                label: Text(l.t('import')),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _backup(context, state),
                icon: const Icon(Icons.lock_outline),
                label: Text(l.t('backup')),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => _restore(context, state),
                icon: const Icon(Icons.restore),
                label: Text(l.t('restore')),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _wipe(context, state),
                icon: const Icon(Icons.delete_forever),
                label: Text(l.t('wipe')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('about'),
            children: [
              Text('${l.t('version')}: 1.0.0 (1)'),
              Text(l.t('disclaimer')),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _export(BuildContext context, AppState state) async {
  final l = state.l10n;
  final document = jsonEncode(state.repo.exportDocument());
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.t('export')),
      content: SizedBox(
        width: double.maxFinite,
        height: 420,
        child: Column(
          children: [
            Text(l.t('exportWarning'), style: const TextStyle(color: Colors.red)),
            Expanded(
              child: SingleChildScrollView(child: SelectableText(document)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: document)),
          child: Text(l.t('copy')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('close')),
        ),
      ],
    ),
  );
}

Future<void> _import(BuildContext context, AppState state) async {
  final l = state.l10n;
  final controller = TextEditingController();
  String? error;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l.t('import')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              maxLines: 8,
              decoration: InputDecoration(
                labelText: l.t('importHint'),
                border: const OutlineInputBorder(),
              ),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final document = jsonDecode(controller.text);
                if (document is! Map<String, Object?>) {
                  throw const FormatException('Not a JSON object');
                }
                await state.importDocument(document);
                if (context.mounted) Navigator.pop(context, true);
              } catch (e) {
                if (context.mounted) setState(() => error = e.toString());
              }
            },
            child: Text(l.t('import')),
          ),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) showMessage(context, l.t('saved'));
}

Future<void> _backup(BuildContext context, AppState state) async {
  final l = state.l10n;
  final passController = TextEditingController();
  final confirmController = TextEditingController();
  String? error;
  final pass = await showDialog<String>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l.t('backup')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: passController,
              obscureText: true,
              decoration: InputDecoration(labelText: l.t('passphrase')),
            ),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: InputDecoration(labelText: l.t('confirmPassphrase')),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              if (passController.text.length < 8) {
                setState(() => error = l.t('passphraseTooShort'));
                return;
              }
              if (passController.text != confirmController.text) {
                setState(() => error = l.t('passphraseMismatch'));
                return;
              }
              Navigator.pop(context, passController.text);
            },
            child: Text(l.t('save')),
          ),
        ],
      ),
    ),
  );
  if (pass == null) return;
  final backup = await BackupCodec.createBackup(state.repo.data, pass);
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l.t('backupCreated')),
      content: SizedBox(
        height: 360,
        width: double.maxFinite,
        child: SingleChildScrollView(child: SelectableText(backup)),
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: backup)),
          child: Text(l.t('copy')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('close')),
        ),
      ],
    ),
  );
}

Future<void> _restore(BuildContext context, AppState state) async {
  final l = state.l10n;
  final contentController = TextEditingController();
  final passController = TextEditingController();
  String? error;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l.t('restore')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: contentController,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: l.t('backupHint'),
                border: const OutlineInputBorder(),
              ),
            ),
            TextField(
              controller: passController,
              obscureText: true,
              decoration: InputDecoration(labelText: l.t('passphrase')),
            ),
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final restored = await BackupCodec.readBackup(
                  contentController.text,
                  passController.text,
                );
                await state.importDocument(restored.toJson());
                if (context.mounted) Navigator.pop(context, true);
              } catch (e) {
                if (context.mounted) setState(() => error = e.toString());
              }
            },
            child: Text(l.t('restore')),
          ),
        ],
      ),
    ),
  );
  if (ok == true && context.mounted) showMessage(context, l.t('restoreSuccess'));
}

Future<void> _wipe(BuildContext context, AppState state) async {
  final l = state.l10n;
  final ok = await confirmDialog(context, l.t('wipeConfirm'), l);
  if (ok) {
    await state.wipe();
    if (context.mounted) showMessage(context, l.t('saved'));
  }
}
