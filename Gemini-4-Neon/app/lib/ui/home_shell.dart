import 'package:flutter/material.dart';

import '../../core/models/user_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import 'body/weight_symptoms_screen.dart';
import 'cycle/cycle_screen.dart';
import 'history/history_screen.dart';
import 'nutrition/nutrition_screen.dart';
import 'overview/day_detail_screen.dart';
import 'overview/overview_screen.dart';
import 'settings/settings_screen.dart';

enum _ShellTab { overview, nutrition, cycle, body, history }

/// Adaptive top-level navigation shell that dynamically displays only the
/// destinations matching the user's visible areas alongside Overview & History (P02, P06).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  _ShellTab _currentTab = _ShellTab.overview;
  int _bodyInitialTab = 0;

  List<_ShellTab> _activeTabs(UserPreferences prefs) {
    final tabs = <_ShellTab>[_ShellTab.overview];
    if (prefs.isModuleVisible(HealthModule.nutrition)) {
      tabs.add(_ShellTab.nutrition);
    }
    if (prefs.isModuleVisible(HealthModule.cycle)) {
      tabs.add(_ShellTab.cycle);
    }
    if (prefs.isModuleVisible(HealthModule.weight) ||
        prefs.isModuleVisible(HealthModule.symptoms)) {
      tabs.add(_ShellTab.body);
    }
    tabs.add(_ShellTab.history);
    return tabs;
  }

  void _navigateToModule(HealthModule module) {
    setState(() {
      switch (module) {
        case HealthModule.nutrition:
          _currentTab = _ShellTab.nutrition;
        case HealthModule.cycle:
          _currentTab = _ShellTab.cycle;
        case HealthModule.weight:
          _bodyInitialTab = 0;
          _currentTab = _ShellTab.body;
        case HealthModule.symptoms:
          _bodyInitialTab = 1;
          _currentTab = _ShellTab.body;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final prefs = widget.controller.preferences;
        final tabs = _activeTabs(prefs);
        final selectedIndex = tabs.contains(_currentTab)
            ? tabs.indexOf(_currentTab)
            : 0;
        final effectiveTab = tabs[selectedIndex];

        final String title = switch (effectiveTab) {
          _ShellTab.overview => l10n.appTitle,
          _ShellTab.nutrition => l10n.nutritionDiary,
          _ShellTab.cycle => l10n.periodTracker,
          _ShellTab.body => prefs.isModuleVisible(HealthModule.weight) &&
                  prefs.isModuleVisible(HealthModule.symptoms)
              ? '${l10n.weight} & ${l10n.symptoms}'
              : prefs.isModuleVisible(HealthModule.weight)
                  ? l10n.weight
                  : l10n.symptoms,
          _ShellTab.history => l10n.navHistory,
        };

        final Widget body = switch (effectiveTab) {
          _ShellTab.overview => OverviewScreen(
              controller: widget.controller,
              onNavigateModule: _navigateToModule,
            ),
          _ShellTab.nutrition => NutritionScreen(controller: widget.controller),
          _ShellTab.cycle => CycleScreen(controller: widget.controller),
          _ShellTab.body => WeightSymptomsScreen(
              key: ValueKey('body_$_bodyInitialTab'),
              controller: widget.controller,
              initialTab: _bodyInitialTab,
            ),
          _ShellTab.history => HistoryScreen(controller: widget.controller),
        };

        return Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(
                icon: const Icon(Icons.view_day_outlined),
                tooltip: l10n.dayDetail,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => DayDetailScreen(
                      controller: widget.controller,
                      initialDate: widget.controller.selectedDate,
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: l10n.settings,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        SettingsScreen(controller: widget.controller),
                  ),
                ),
              ),
            ],
          ),
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (idx) {
              setState(() => _currentTab = tabs[idx]);
            },
            destinations: [
              for (final tab in tabs)
                switch (tab) {
                  _ShellTab.overview => NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: l10n.navOverview,
                    ),
                  _ShellTab.nutrition => NavigationDestination(
                      icon: const Icon(Icons.restaurant_outlined),
                      selectedIcon: const Icon(Icons.restaurant_rounded),
                      label: l10n.navNutrition,
                    ),
                  _ShellTab.cycle => NavigationDestination(
                      icon: const Icon(Icons.water_drop_outlined),
                      selectedIcon: const Icon(Icons.water_drop_rounded),
                      label: l10n.navCycle,
                    ),
                  _ShellTab.body => NavigationDestination(
                      icon: const Icon(Icons.monitor_weight_outlined),
                      selectedIcon: const Icon(Icons.monitor_weight_rounded),
                      label: l10n.navBody,
                    ),
                  _ShellTab.history => NavigationDestination(
                      icon: const Icon(Icons.history_outlined),
                      selectedIcon: const Icon(Icons.history_rounded),
                      label: l10n.navHistory,
                    ),
                },
            ],
          ),
        );
      },
    );
  }
}
