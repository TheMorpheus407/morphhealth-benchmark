import 'package:flutter/material.dart';

import '../../core/config/food_api_config.dart';
import '../../core/crypto/vault_crypto.dart';
import '../../core/models/user_preferences.dart';
import '../../core/models/weight_entry.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../nutrition/nutrition_goals_screen.dart';

/// Settings screen covering Language (DE/EN), Theme, Visible Areas, Weight Unit,
/// Cycle Journal-Only Mode, Open Food Facts Control, Portable JSON Export/Import,
/// Passphrase-Protected `.mhbackup` Create/Restore, and Secure Data Wipe (P02, P07, P08).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  void _snack(BuildContext context, String msg) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _exportPortableJson(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.plaintextWarningTitle),
        content: Text(l10n.plaintextWarningBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.exportJson),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final saved = await controller.exportPortableJsonToDevice();
      if (saved != null && context.mounted) {
        _snack(
          context,
          l10n.t('Export gespeichert: ${saved.name}', 'Export saved: ${saved.name}'),
        );
      }
    } catch (e) {
      if (context.mounted) _snack(context, '${l10n.t('Fehler', 'Error')}: $e');
    }
  }

  Future<void> _importPortableJson(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.importReplaceWarningTitle),
        content: Text(l10n.importReplaceWarningBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.importJson),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      final report = await controller.importPortableJsonFromDevice();
      if (report != null && context.mounted) {
        _snack(
          context,
          l10n.t(
            'Import abgeschlossen (${report.totalEntries} Einträge übernommen).',
            'Import complete (${report.totalEntries} entries restored).',
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        _snack(
          context,
          l10n.t('Import fehlgeschlagen: $e', 'Import failed: $e'),
        );
      }
    }
  }

  Future<void> _createEncryptedBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var obscure = true;
    String? error;

    final passphrase = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.createBackup),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.passphraseMinHint,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: l10n.passphrase,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: l10n.confirmPassphrase,
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final p = passCtrl.text;
                if (p.length < 8) {
                  setState(() => error = l10n.passphraseMinHint);
                  return;
                }
                if (p != confirmCtrl.text) {
                  setState(() => error = l10n.passphraseMismatch);
                  return;
                }
                Navigator.pop(ctx, p);
              },
              child: Text(l10n.createBackup),
            ),
          ],
        ),
      ),
    );
    if (passphrase == null || !context.mounted) return;

    try {
      final saved = await controller.exportEncryptedBackupToDevice(passphrase);
      if (saved != null && context.mounted) {
        _snack(
          context,
          l10n.t(
            'Verschlüsselte Sicherung gespeichert: ${saved.name}',
            'Encrypted backup saved: ${saved.name}',
          ),
        );
      }
    } catch (e) {
      if (context.mounted) _snack(context, '${l10n.t('Fehler', 'Error')}: $e');
    }
  }

  Future<void> _restoreEncryptedBackup(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final passCtrl = TextEditingController();
    var obscure = true;
    String? error;

    final passphrase = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.restoreBackup),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.importReplaceWarningBody,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                obscureText: obscure,
                decoration: InputDecoration(
                  labelText: l10n.passphrase,
                  errorText: error,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => setState(() => obscure = !obscure),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                if (passCtrl.text.isEmpty) {
                  setState(
                    () => error = l10n.t(
                      'Bitte Passphrase eingeben.',
                      'Please enter passphrase.',
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx, passCtrl.text);
              },
              child: Text(l10n.restoreBackup),
            ),
          ],
        ),
      ),
    );
    if (passphrase == null || !context.mounted) return;

    try {
      final report =
          await controller.restoreEncryptedBackupFromDevice(passphrase);
      if (report != null && context.mounted) {
        _snack(
          context,
          l10n.t(
            'Sicherung wiederhergestellt (${report.totalEntries} Einträge).',
            'Backup restored (${report.totalEntries} entries).',
          ),
        );
      }
    } on VaultCryptoException catch (e) {
      if (context.mounted) {
        _snack(
          context,
          e.code == 'authentication_failed'
              ? l10n.t(
                  'Falsche Passphrase oder beschädigte Sicherungsdatei.',
                  'Incorrect passphrase or corrupted backup file.',
                )
              : e.message,
        );
      }
    } catch (e) {
      if (context.mounted) {
        _snack(
          context,
          l10n.t('Wiederherstellung fehlgeschlagen: $e', 'Restore failed: $e'),
        );
      }
    }
  }

  Future<void> _editFoodApiUrl(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ctrl = TextEditingController(
      text: controller.preferences.foodApiBaseUrlOverride ??
          controller.defaultFoodApiConfig.baseUrl,
    );
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.foodApiServer),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${l10n.t('Standard', 'Default')}: ${controller.defaultFoodApiConfig.baseUrl}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'HTTPS Origin',
                  errorText: error,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await controller.setFoodApiBaseUrlOverride(null);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(l10n.reset),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  final normalized = FoodApiConfig.normalizeOrigin(ctrl.text);
                  await controller.setFoodApiBaseUrlOverride(normalized);
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (_) {
                  setState(
                    () => error = l10n.t(
                      'Bitte eine gültige HTTPS-URL angeben.',
                      'Please enter a valid HTTPS origin.',
                    ),
                  );
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _wipeAllData(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteAllDataTitle),
        content: Text(l10n.deleteAllDataBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.deleteAllData),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await controller.wipeAllLocalData();
    if (context.mounted) {
      _snack(context, l10n.deleteAllSuccess);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final prefs = controller.preferences;

        return Scaffold(
          appBar: AppBar(title: Text(l10n.settings)),
          body: SafeArea(
            top: false,
            child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                children: [
                  // Language & Theme
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.language,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'de',
                                label: Text(l10n.german),
                              ),
                              ButtonSegment(
                                value: 'en',
                                label: Text(l10n.english),
                              ),
                            ],
                            selected: {prefs.languageCode},
                            onSelectionChanged: (s) =>
                                controller.setLanguage(s.first),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.appearance,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'system',
                                label: Text(l10n.themeSystem),
                              ),
                              ButtonSegment(
                                value: 'light',
                                label: Text(l10n.themeLight),
                              ),
                              ButtonSegment(
                                value: 'dark',
                                label: Text(l10n.themeDark),
                              ),
                            ],
                            selected: {prefs.themeMode},
                            onSelectionChanged: (s) =>
                                controller.setThemeMode(s.first),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Visible Modules
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Text(
                              l10n.modulesSection,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          for (final mod in HealthModule.values)
                            SwitchListTile(
                              title: Text(l10n.moduleName(mod)),
                              value: prefs.isModuleVisible(mod),
                              onChanged: (v) =>
                                  controller.toggleModule(mod, v),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Preferences: Weight unit, Cycle journal-only, Nutrition goals
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(Icons.flag_outlined),
                          title: Text(l10n.dailyGoals),
                          subtitle: Text(l10n.dailyGoalsSubtitle),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  NutritionGoalsScreen(controller: controller),
                            ),
                          ),
                        ),
                        const Divider(),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(child: Text(l10n.weightUnit)),
                              SegmentedButton<WeightUnit>(
                                segments: const [
                                  ButtonSegment(
                                    value: WeightUnit.kg,
                                    label: Text('kg'),
                                  ),
                                  ButtonSegment(
                                    value: WeightUnit.lb,
                                    label: Text('lb'),
                                  ),
                                ],
                                selected: {prefs.weightUnit},
                                onSelectionChanged: (s) =>
                                    controller.setWeightUnit(s.first),
                              ),
                            ],
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          title: Text(l10n.journalOnlyMode),
                          subtitle: Text(l10n.journalOnlySubtitle),
                          value: prefs.cycleJournalOnly,
                          onChanged: controller.setCycleJournalOnly,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Open Food Facts Online Control
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: Text(l10n.onlineSearch),
                          subtitle: Text(
                            l10n.t(
                              'Erlaubt lesende Produktabfragen über Open Food Facts.',
                              'Allows read-only product lookups via Open Food Facts.',
                            ),
                          ),
                          value: prefs.onlineFoodSearchEnabled,
                          onChanged: controller.setOnlineFoodSearchEnabled,
                        ),
                        const Divider(),
                        ListTile(
                          leading: const Icon(Icons.dns_outlined),
                          title: Text(l10n.foodApiServer),
                          subtitle: Text(
                            controller.effectiveFoodApiConfig.baseUrl,
                          ),
                          trailing: const Icon(Icons.edit_outlined, size: 18),
                          onTap: () => _editFoodApiUrl(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Privacy, Encrypted Backup, Portable JSON Export/Import, Wipe
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.lock_outline_rounded,
                                size: 20,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.privacyAndData,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.localEncryptedNote,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.encryptedBackup,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _createEncryptedBackup(context),
                                  icon: const Icon(
                                    Icons.enhanced_encryption_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.t('Erstellen', 'Create'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _restoreEncryptedBackup(context),
                                  icon: const Icon(
                                    Icons.restore_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.t('Wiederherstellen', 'Restore'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.portableJson,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _exportPortableJson(context),
                                  icon: const Icon(
                                    Icons.upload_file_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.t('Exportieren', 'Export'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                  onPressed: controller.isBusy
                                      ? null
                                      : () => _importPortableJson(context),
                                  icon: const Icon(
                                    Icons.download_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    l10n.t('Importieren', 'Import'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Divider(),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor:
                                  Theme.of(context).colorScheme.error,
                              side: BorderSide(
                                color: Theme.of(context)
                                    .colorScheme
                                    .error
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                            onPressed: controller.isBusy
                                ? null
                                : () => _wipeAllData(context),
                            icon: const Icon(Icons.delete_forever_outlined),
                            label: Text(l10n.deleteAllData),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (controller.isBusy)
                const Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: LinearProgressIndicator(),
                ),
            ],
          ),
          ),
        );
      },
    );
  }
}
