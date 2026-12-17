import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../platform/platform_bridge.dart';
import '../../state/app_controller.dart';
import '../../version.dart';
import '../errors.dart';
import '../format.dart';
import '../labels.dart';
import '../widgets/common.dart';
import 'data_operations.dart';
import 'goals_screen.dart';

/// Einstellungen der Installation.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: <Widget>[
            _languageCard(context),
            const SizedBox(height: 12),
            _appearanceCard(context),
            const SizedBox(height: 12),
            _areasCard(context),
            const SizedBox(height: 12),
            _weightUnitCard(context),
            const SizedBox(height: 12),
            _goalsCard(context),
            const SizedBox(height: 12),
            _switchCard(
              context,
              title: l10n.settingsOnlineSearch,
              hint: l10n.settingsOnlineSearchHint,
              icon: Icons.cloud_outlined,
              value: controller.settings.onlineSearchEnabled,
              onChanged: (value) => _update(
                context,
                (s) => s.copyWith(onlineSearchEnabled: value),
              ),
            ),
            const SizedBox(height: 12),
            _switchCard(
              context,
              title: l10n.settingsForecast,
              hint: l10n.settingsForecastHint,
              icon: Icons.insights_outlined,
              value: controller.settings.cycleForecastEnabled,
              onChanged: (value) => _update(
                context,
                (s) => s.copyWith(cycleForecastEnabled: value),
              ),
            ),
            const SizedBox(height: 12),
            _dataCard(context),
            const SizedBox(height: 12),
            _StorageCard(controller: controller),
            const SizedBox(height: 12),
            _aboutCard(context),
          ],
        ),
      ),
    );
  }

  Future<void> _update(
    BuildContext context,
    AppSettings Function(AppSettings current) change,
  ) async {
    try {
      await controller.updateSettings(change);
    } catch (error) {
      if (!context.mounted) return;
      await showErrorDialog(context, error);
    }
  }

  // ------------------------------------------------------- Darstellung

  Widget _languageCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      title: l10n.settingsLanguage,
      icon: Icons.language_outlined,
      child: SegmentedButton<String>(
        segments: <ButtonSegment<String>>[
          ButtonSegment<String>(
            value: 'de',
            label: Text(l10n.settingsLanguageDe),
          ),
          ButtonSegment<String>(
            value: 'en',
            label: Text(l10n.settingsLanguageEn),
          ),
        ],
        selected: <String>{controller.settings.locale},
        onSelectionChanged: (values) =>
            _update(context, (s) => s.copyWith(locale: values.first)),
      ),
    );
  }

  Widget _appearanceCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      title: l10n.settingsAppearance,
      icon: Icons.palette_outlined,
      child: SegmentedButton<ThemeSetting>(
        segments: <ButtonSegment<ThemeSetting>>[
          ButtonSegment<ThemeSetting>(
            value: ThemeSetting.system,
            label: Text(l10n.settingsThemeSystem),
          ),
          ButtonSegment<ThemeSetting>(
            value: ThemeSetting.light,
            label: Text(l10n.settingsThemeLight),
          ),
          ButtonSegment<ThemeSetting>(
            value: ThemeSetting.dark,
            label: Text(l10n.settingsThemeDark),
          ),
        ],
        selected: <ThemeSetting>{controller.settings.theme},
        onSelectionChanged: (values) =>
            _update(context, (s) => s.copyWith(theme: values.first)),
      ),
    );
  }

  Widget _areasCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = controller.settings;
    return SectionCard(
      title: l10n.settingsAreas,
      subtitle: l10n.settingsAreasHint,
      icon: Icons.dashboard_customize_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final area in Area.values)
            SwitchListTile(
              value: settings.isAreaVisible(area),
              title: Text(Labels.area(l10n, area)),
              subtitle: Text(switch (area) {
                Area.nutrition => l10n.areaNutritionDesc,
                Area.cycle => l10n.areaCycleDesc,
                Area.weight => l10n.areaWeightDesc,
                Area.symptoms => l10n.areaSymptomsDesc,
              }),
              onChanged: (value) => _update(
                context,
                (s) => s.copyWith(
                  areasVisible: <Area, bool>{...s.areasVisible, area: value},
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _weightUnitCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      title: l10n.settingsWeightUnit,
      icon: Icons.monitor_weight_outlined,
      child: SegmentedButton<WeightUnit>(
        segments: <ButtonSegment<WeightUnit>>[
          ButtonSegment<WeightUnit>(
            value: WeightUnit.kg,
            label: Text(Labels.weightUnit(l10n, WeightUnit.kg)),
          ),
          ButtonSegment<WeightUnit>(
            value: WeightUnit.lb,
            label: Text(Labels.weightUnit(l10n, WeightUnit.lb)),
          ),
        ],
        selected: <WeightUnit>{controller.settings.weightUnit},
        onSelectionChanged: (values) =>
            _update(context, (s) => s.copyWith(weightUnit: values.first)),
      ),
    );
  }

  Widget _goalsCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final goals = controller.settings.goals;
    final rows = <Widget>[
      if (goals.waterMl != null)
        KeyValueRow(
          label: l10n.goalsWater,
          value: '${Fmt.number(context, goals.waterMl!, decimals: 0)} ml',
        ),
      if (goals.energyKcal != null)
        KeyValueRow(
          label: l10n.goalsEnergy,
          value: '${Fmt.number(context, goals.energyKcal!, decimals: 0)} ${l10n.commonKcal}',
        ),
      if (goals.proteinG != null)
        KeyValueRow(
          label: l10n.goalsProtein,
          value: '${Fmt.number(context, goals.proteinG!, decimals: 1)} ${l10n.commonUnitGram}',
        ),
      if (goals.carbohydratesG != null)
        KeyValueRow(
          label: l10n.goalsCarbohydrates,
          value: '${Fmt.number(context, goals.carbohydratesG!, decimals: 1)} ${l10n.commonUnitGram}',
        ),
      if (goals.fatG != null)
        KeyValueRow(
          label: l10n.goalsFat,
          value: '${Fmt.number(context, goals.fatG!, decimals: 1)} ${l10n.commonUnitGram}',
        ),
    ];
    return SectionCard(
      title: l10n.settingsGoals,
      subtitle: l10n.settingsGoalsHint,
      icon: Icons.flag_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (rows.isEmpty)
            Text(l10n.nutritionNoGoal, style: theme.textTheme.bodyMedium)
          else
            ...rows,
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(l10n.settingsGoalsEdit),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => GoalsScreen(controller: controller),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchCard(
    BuildContext context, {
    required String title,
    required String hint,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Card(
      child: SwitchListTile(
        value: value,
        title: Text(title),
        subtitle: Text(hint),
        secondary: Icon(icon),
        onChanged: onChanged,
      ),
    );
  }

  // --------------------------------------------------------------- Daten

  Widget _dataCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SectionCard(
      title: l10n.settingsData,
      icon: Icons.folder_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: Text(l10n.settingsExport),
            subtitle: Text(l10n.settingsExportHint),
            onTap: () => exportData(context, controller),
          ),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined),
            title: Text(l10n.settingsImport),
            subtitle: Text(l10n.settingsImportHint),
            onTap: () => importData(context, controller),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l10n.settingsBackup),
            subtitle: Text(l10n.settingsBackupHint),
            onTap: () => createBackup(context, controller),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: Text(l10n.settingsRestore),
            subtitle: Text(l10n.settingsRestoreHint),
            onTap: () => restoreBackup(context, controller),
          ),
          const Divider(height: 16),
          ListTile(
            leading: Icon(
              Icons.delete_forever_outlined,
              color: theme.colorScheme.error,
            ),
            title: Text(
              l10n.settingsDeleteAll,
              style: TextStyle(color: theme.colorScheme.error),
            ),
            subtitle: Text(l10n.settingsDeleteAllHint),
            onTap: () => deleteAllData(context, controller),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- Über

  Widget _aboutCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final counts = controller.app.recordCounts();
    final total = counts.values.fold<int>(0, (sum, value) => sum + value);
    final origin = controller.foodOrigin;
    final warnings = controller.recoveryWarnings;
    return SectionCard(
      title: l10n.settingsAbout,
      icon: Icons.info_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          KeyValueRow(label: l10n.settingsVersion, value: kAppVersion),
          KeyValueRow(
            label: l10n.settingsRecords,
            value: l10n.settingsRecordsTotal(total),
          ),
          for (final entry in counts.entries)
            if (entry.value > 0 && RecordKind.fromKey(entry.key) != null)
              KeyValueRow(
                label: Labels.recordKind(l10n, RecordKind.fromKey(entry.key)!),
                value: entry.value.toString(),
              ),
          KeyValueRow(
            label: l10n.settingsFoodOrigin,
            value: origin.isEmpty ? l10n.settingsFoodOriginNone : origin,
          ),
          if (warnings.isNotEmpty) ...<Widget>[
            const Divider(height: 24),
            Text(
              l10n.settingsRecoveryWarnings,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(l10n.recoveryWarningsHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            for (final warning in warnings)
              Text('• $warning', style: theme.textTheme.bodySmall),
          ],
          const Divider(height: 24),
          Text(l10n.settingsSecurity, style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(l10n.settingsSecurityText, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(l10n.settingsNoAccount, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          Text(
            l10n.settingsOffLicense,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kennzahlen des lokalen Speichers.
class _StorageCard extends StatefulWidget {
  const _StorageCard({required this.controller});

  final AppController controller;

  @override
  State<_StorageCard> createState() => _StorageCardState();
}

class _StorageCardState extends State<_StorageCard> {
  Future<StorageInfo>? _future;
  int _revision = -1;

  void _refresh() {
    _future = widget.controller.storageInfo();
    _revision = widget.controller.revision;
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    if (_revision != widget.controller.revision) {
      _refresh();
    }
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<StorageInfo>(
      future: _future,
      builder: (context, snapshot) {
        final info = snapshot.data;
        return SectionCard(
          title: l10n.settingsStorage,
          icon: Icons.storage_outlined,
          child: info == null
              ? Row(
                  children: <Widget>[
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        snapshot.hasError
                            ? describeError(context, snapshot.error!)
                            : l10n.commonLoading,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    KeyValueRow(
                      label: l10n.settingsStorage,
                      value: l10n.settingsJournalSize(
                        Fmt.bytes(context, info.journalBytes),
                      ),
                    ),
                    KeyValueRow(
                      label: l10n.settingsKeyWrap,
                      value: info.keyWrapPresent ? l10n.commonYes : l10n.commonNo,
                    ),
                    KeyValueRow(
                      label: l10n.settingsKeystore,
                      value: '${info.keystore} · ${info.keystoreAlias}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.settingsDataDir,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    SelectableText(
                      info.dataDir,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
        );
      },
    );
  }
}
