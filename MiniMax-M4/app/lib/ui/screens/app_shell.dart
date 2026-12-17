import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import 'cycle_screen.dart';
import 'history_screen.dart';
import 'nutrition_screen.dart';
import 'overview_screen.dart';
import 'settings_screen.dart';
import 'symptoms_screen.dart';
import 'trends_screen.dart';
import 'weight_screen.dart';

/// Rahmen der Anwendung: Titelleiste, fünf Bereiche und Navigationsleiste.
///
/// Die Bereichsbildschirme werden erst gebaut, wenn sie zum ersten Mal
/// ausgewählt wurden, und bleiben danach mit ihrem Zustand erhalten.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const int _nutrition = 1;
  static const int _cycle = 2;
  static const int _weight = 3;
  static const int _symptoms = 4;

  int _index = 0;
  final Set<int> _visited = <int>{0};
  List<String> _dismissedWarnings = const <String>[];
  bool _warningsDismissed = false;

  void _select(int index) {
    if (_index == index) return;
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  void _openArea(Area area) {
    _select(switch (area) {
      Area.nutrition => _nutrition,
      Area.cycle => _cycle,
      Area.weight => _weight,
      Area.symptoms => _symptoms,
    });
  }

  void _push(Widget screen) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  String _title(AppLocalizations l10n) => switch (_index) {
        _nutrition => l10n.navNutrition,
        _cycle => l10n.navCycle,
        _weight => l10n.navWeight,
        _symptoms => l10n.navSymptoms,
        _ => l10n.overviewTitle,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    final warnings = controller.recoveryWarnings;
    if (!listEquals(warnings, _dismissedWarnings)) {
      _dismissedWarnings = warnings;
      _warningsDismissed = false;
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(_title(l10n)),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.show_chart),
            tooltip: l10n.navTrends,
            onPressed: () => _push(TrendsScreen(controller: controller)),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: l10n.navHistory,
            onPressed: () => _push(HistoryScreen(controller: controller)),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.navSettings,
            onPressed: () => _push(SettingsScreen(controller: controller)),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          if (warnings.isNotEmpty && !_warningsDismissed)
            _RecoveryBanner(
              warnings: warnings,
              onDismiss: () => setState(() => _warningsDismissed = true),
            ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: <Widget>[
                OverviewScreen(
                  controller: controller,
                  onOpenArea: _openArea,
                  onOpenSettings: () =>
                      _push(SettingsScreen(controller: controller)),
                ),
                _visited.contains(_nutrition)
                    ? NutritionScreen(controller: controller)
                    : const SizedBox.shrink(),
                _visited.contains(_cycle)
                    ? CycleScreen(controller: controller)
                    : const SizedBox.shrink(),
                _visited.contains(_weight)
                    ? WeightScreen(controller: controller)
                    : const SizedBox.shrink(),
                _visited.contains(_symptoms)
                    ? SymptomsScreen(controller: controller)
                    : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _select,
        destinations: <NavigationDestination>[
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: l10n.navOverview,
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_outlined),
            selectedIcon: const Icon(Icons.restaurant),
            label: l10n.navNutrition,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            selectedIcon: const Icon(Icons.favorite),
            label: l10n.navCycle,
          ),
          NavigationDestination(
            icon: const Icon(Icons.monitor_weight_outlined),
            selectedIcon: const Icon(Icons.monitor_weight),
            label: l10n.navWeight,
          ),
          NavigationDestination(
            icon: const Icon(Icons.healing_outlined),
            selectedIcon: const Icon(Icons.healing),
            label: l10n.navSymptoms,
          ),
        ],
      ),
    );
  }
}

/// Hinweisbanner für beschädigte Zeilen, die beim Öffnen entfernt wurden.
class _RecoveryBanner extends StatelessWidget {
  const _RecoveryBanner({required this.warnings, required this.onDismiss});

  final List<String> warnings;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final foreground = theme.colorScheme.onErrorContainer;
    return Material(
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: <Widget>[
            Icon(Icons.warning_amber_outlined, color: foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.recoveryWarningsTitle,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(color: foreground),
                  ),
                  Text(
                    l10n.recoveryWarningsHint,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: foreground),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: Text(l10n.recoveryWarningsTitle),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final warning in warnings)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text('• $warning'),
                        ),
                    ],
                  ),
                  actions: <Widget>[
                    FilledButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      child: Text(l10n.commonOk),
                    ),
                  ],
                ),
              ),
              child: Text(l10n.commonDetails),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: l10n.commonClose,
              color: foreground,
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}
