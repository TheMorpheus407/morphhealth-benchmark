import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';

import '../core/l10n_ext.dart';
import 'shared.dart';
import '../shared/models.dart';
import 'trend_screen.dart';
import 'history_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _lastMessage;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final targets = data.settings.targets;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('settings.title'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _group(context, l10n.t('settings.language'), [
            ListTile(
              leading: const Icon(Icons.language_outlined),
              title: Text(l10n.t('settings.language')),
              trailing: _SegmentedControl<String>(
                value: data.settings.locale,
                options: {
                  'system': l10n.t('settings.language.system'),
                  'de': l10n.t('settings.language.de'),
                  'en': l10n.t('settings.language.en'),
                },
                onChanged: (v) => _setLocale(context, v),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.unit'), [
            ListTile(
              leading: const Icon(Icons.monitor_weight_outlined),
              title: Text(l10n.t('settings.unit')),
              trailing: _SegmentedControl<String>(
                value: data.settings.weightUnit,
                options: {'kg': 'kg', 'lb': 'lb'},
                onChanged: (v) => _setUnit(context, v),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.targets'), [
            ListTile(
              title: Text(l10n.t('settings.target.water')),
              trailing: _IntField(
                key: ValueKey('water_${targets.waterMl}'),
                initial: targets.waterMl,
                onSave: (v) => _setTarget(context, 'waterMl', v),
              ),
            ),
            ListTile(
              title: Text(l10n.t('settings.target.calories')),
              trailing: _IntField(
                key: ValueKey('calories_${targets.caloriesKcal}'),
                initial: targets.caloriesKcal,
                onSave: (v) => _setTarget(context, 'caloriesKcal', v),
              ),
            ),
            ListTile(
              title: Text(l10n.t('settings.target.protein')),
              trailing: _IntField(
                key: ValueKey('protein_${targets.proteinG}'),
                initial: targets.proteinG,
                onSave: (v) => _setTarget(context, 'proteinG', v),
              ),
            ),
            ListTile(
              title: Text(l10n.t('settings.target.carbs')),
              trailing: _IntField(
                key: ValueKey('carbs_${targets.carbsG}'),
                initial: targets.carbsG,
                onSave: (v) => _setTarget(context, 'carbsG', v),
              ),
            ),
            ListTile(
              title: Text(l10n.t('settings.target.fat')),
              trailing: _IntField(
                key: ValueKey('fat_${targets.fatG}'),
                initial: targets.fatG,
                onSave: (v) => _setTarget(context, 'fatG', v),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.overview'), [
            for (final key in ['nutrition', 'cycle', 'weight', 'symptoms'])
              SwitchListTile(
                title: Text(l10n.t('day.$key'.replaceFirst('day.', 'day.'))),
                value: data.settings.overviewSections[key] ?? true,
                onChanged: (v) => _setOverviewSection(context, key, v),
                secondary: Icon(_overviewIcon(key)),
              ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.cycleForecast'), [
            SwitchListTile(
              title: Text(l10n.t('settings.cycleForecast')),
              subtitle: Text(l10n.t('settings.cycleForecastHint')),
              value: data.settings.cycleForecastEnabled,
              onChanged: (v) => _setForecastEnabled(context, v),
              secondary: const Icon(Icons.water_drop_outlined),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('trend.title'), [
            ListTile(
              leading: const Icon(Icons.show_chart_outlined),
              title: Text(l10n.t('trend.title')),
              subtitle: Text(l10n.t('trend.chart')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => pushScreen(context, const TrendScreen()),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.data.title'), [
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(l10n.t('settings.data.export')),
              subtitle: Text('${l10n.t('settings.data.exportPlaintextAck')} (JSON, Klartext)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _export(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.t('settings.data.import')),
              subtitle: Text(l10n.t('settings.data.importHint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _import(context),
            ),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(l10n.t('settings.data.backup')),
              subtitle: Text(l10n.t('settings.data.backupHint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _createBackup(context),
            ),
            ListTile(
              leading: const Icon(Icons.restore_from_trash_outlined),
              title: Text(l10n.t('settings.data.restoreBackup')),
              subtitle: Text(l10n.t('settings.data.restoreHint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _restoreBackup(context),
            ),
            ListTile(
              leading: Icon(Icons.delete_forever_outlined, color: Theme.of(context).colorScheme.error),
              title: Text(l10n.t('settings.data.deleteAll'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
              subtitle: Text(l10n.t('settings.data.deleteAllHint')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _deleteAll(context),
            ),
          ]),
          const SizedBox(height: 12),
          _group(context, l10n.t('settings.about.title'), [
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.t('settings.about.privacy')),
              subtitle: Text(l10n.t('settings.about.privacyText')),
              isThreeLine: true,
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.t('settings.about.version')),
              subtitle: const Text('1.0.0'),
            ),
          ]),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _group(BuildContext context, String title, List<Widget> children) {
    final l10n = context.l10n;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700, color: Theme.of(context).colorScheme.primary)),
          ),
          Theme(data: Theme.of(context).copyWith(dividerTheme: const DividerThemeData(space: 0, thickness: 1, color: Color(0xFFECE7DC))), child: Column(children: [for (final c in children) DefaultTextStyle(style: TextStyle(fontSize: 14), child: c)])),
        ],
      ),
    );
  }

  IconData _overviewIcon(String key) {
    switch (key) {
      case 'nutrition':
        return Icons.restaurant_outlined;
      case 'cycle':
        return Icons.water_drop_outlined;
      case 'weight':
        return Icons.monitor_weight_outlined;
      default:
        return Icons.self_improvement_outlined;
    }
  }

  void _setLocale(BuildContext context, String v) async {
    await context.store.setLocale(v);
    showSnack(context, context.l10n.t('settings.saved'));
  }

  void _setUnit(BuildContext context, String v) async {
    await context.store.setWeightUnit(v);
    showSnack(context, context.l10n.t('settings.saved'));
  }

  void _setTarget(BuildContext context, String key, int? value) async {
    final target = context.store.data.settings.targets;
    final t = DailyTargets(
      waterMl: key == 'waterMl' ? value : target.waterMl,
      caloriesKcal: key == 'caloriesKcal' ? value : target.caloriesKcal,
      proteinG: key == 'proteinG' ? value : target.proteinG,
      carbsG: key == 'carbsG' ? value : target.carbsG,
      fatG: key == 'fatG' ? value : target.fatG,
    );
    await context.store.setTargets(t);
    showSnack(context, context.l10n.t('settings.saved'));
  }

  void _setOverviewSection(BuildContext context, String key, bool v) async {
    await context.store.setOverviewSection(key, v);
    showSnack(context, context.l10n.t('settings.saved'));
  }

  void _setForecastEnabled(BuildContext context, bool v) async {
    await context.store.setCycleForecastEnabled(v);
    showSnack(context, context.l10n.t('settings.saved'));
  }

  Future<void> _export(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.t('settings.exportAck'),
      message: l10n.t('settings.exportAckWarning'),
      confirmLabel: l10n.t('settings.data.exportPlaintextAck'),
    );
    if (ok != true) return;
    try {
      final bytes = await context.store.exportPlaintextDocument();
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.t('settings.data.export'),
        fileName: 'morphhealth-export-${DateTime.now().toIso8601String().substring(0, 10)}.json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: bytes,
      );
      if (path != null) {
        showSnack(context, l10n.t('settings.exportSaved'));
      }
    } catch (e) {
      showSnack(context, '${l10n.t('common.error')}: $e');
    }
  }

  Future<void> _import(BuildContext context) async {
    final l10n = context.l10n;
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: l10n.t('settings.data.import'),
        allowedExtensions: const ['json'],
        type: FileType.custom,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final bytes = file.bytes;
      if (bytes == null) {
        showSnack(context, l10n.t('settings.importInvalid'));
        return;
      }
      final text = String.fromCharCodes(bytes);
      try {
        await context.store.validateImportDocument(text);
      } on FormatException catch (e) {
        showSnack(context, '${l10n.t('settings.importInvalid')}: ${e.toString()}');
        return;
      }
      final confirmed = await confirmDialog(
        context,
        title: l10n.t('settings.data.import'),
        message: l10n.t('settings.data.importHint'),
        confirmLabel: l10n.t('common.ok'),
      );
      if (confirmed != true) return;
      await context.store.importPlaintextDocument(text);
      showSnack(context, l10n.t('settings.importDone'));
    } catch (e) {
      showSnack(context, '${l10n.t('common.error')}: $e');
    }
  }

  Future<void> _createBackup(BuildContext context) async {
    final l10n = context.l10n;
    final passphrase1 = await _askPassphrase(context, repeat: false);
    if (passphrase1 == null) return;
    if (passphrase1.length < 8) {
      showSnack(context, l10n.t('validation.passphraseMin'));
      return;
    }
    final passphrase2 = await _askPassphrase(context, repeat: true);
    if (passphrase2 == null) return;
    if (passphrase1 != passphrase2) {
      showSnack(context, l10n.t('validation.passphraseMin'));
      return;
    }
    try {
      final bytes = await context.store.createEncryptedBackup(passphrase1);
      await FilePicker.platform.saveFile(
        dialogTitle: l10n.t('settings.data.backup'),
        fileName: 'morphhealth-backup-${DateTime.now().toIso8601String().substring(0, 10)}.mhbk',
        type: FileType.custom,
        allowedExtensions: const ['mhbk'],
        bytes: bytes,
      );
      showSnack(context, l10n.t('settings.backupSaved'));
    } catch (e) {
      showSnack(context, '${l10n.t('common.error')}: $e');
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final l10n = context.l10n;
    try {
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: l10n.t('settings.data.restoreBackup'),
        type: FileType.custom,
        allowedExtensions: const ['mhbk'],
      );
      if (result == null || result.files.isEmpty) return;
      final fileBytes = result.files.first.bytes;
      if (fileBytes == null) {
        showSnack(context, l10n.t('settings.importInvalid'));
        return;
      }
      final passphrase = await _askPassphrase(context, repeat: false);
      if (passphrase == null) return;
      final ok = await confirmDialog(
        context,
        title: l10n.t('settings.data.restoreBackup'),
        message: l10n.t('settings.data.restoreHint'),
        confirmLabel: l10n.t('common.ok'),
      );
      if (ok != true) return;
      await context.store.restoreEncryptedBackup(passphrase, Uint8List.fromList(fileBytes));
      showSnack(context, l10n.t('settings.restoreDone'));
    } catch (e) {
      showSnack(context, '${l10n.t('common.error')}: $e');
    }
  }

  Future<void> _deleteAll(BuildContext context) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context,
      title: l10n.t('settings.data.deleteConfirm'),
      message: l10n.t('settings.deleteAllWarning'),
      confirmLabel: l10n.t('common.delete'),
      destructive: true,
    );
    if (ok != true) return;
    await context.store.deleteAllData();
    showSnack(context, l10n.t('settings.deleteAllDone'));
  }

  Future<String?> _askPassphrase(BuildContext context, {required bool repeat}) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(repeat ? l10n.t('settings.backupPassphraseRepeat') : l10n.t('settings.backupPassphrasePrompt')),
          content: TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(border: OutlineInputBorder()),
            onChanged: (_) {},
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.t('common.cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: Text(l10n.t('common.save'))),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result == null || result.isEmpty) return null;
    return result;
  }
}

/// Einstellbare Segmente.
class _SegmentedControl<T> extends StatelessWidget {
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  const _SegmentedControl({required this.value, required this.options, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      children: options.entries.map((e) {
        final selected = e.key == value;
        return ChoiceChip(
          label: Text(e.value),
          selected: selected,
          onSelected: (_) => onChanged(e.key),
          visualDensity: VisualDensity.compact,
        );
      }).toList(),
    );
  }
}

/// Zahlen-Eingabe für Ziele.
class _IntField extends StatefulWidget {
  final int? initial;
  final void Function(int?) onSave;

  const _IntField({super.key, this.initial, required this.onSave});

  @override
  State<_IntField> createState() => _IntFieldState();
}

class _IntFieldState extends State<_IntField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial?.toString() ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: TextField(
        controller: _controller,
        keyboardType: TextInputType.number,
        onSubmitted: (v) => widget.onSave(int.tryParse(v.trim())),
        decoration: InputDecoration(
          border: const OutlineInputBorder(),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          labelText: '—',
        ),
      ),
    );
  }
}
