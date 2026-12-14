import 'package:flutter/material.dart';

import 'core/app_config.dart';
import 'core/app_store.dart';
import 'core/app_theme.dart';
import 'core/l10n.dart';
import 'core/l10n_ext.dart';
import 'ui/shared.dart';
import 'ui/overview_screen.dart';
import 'ui/nutrition_screen.dart';
import 'ui/cycle_screen.dart';
import 'ui/weight_screen.dart';
import 'ui/symptoms_screen.dart';
import 'ui/settings_screen.dart';
import 'ui/history_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(config: AppConfig.fromEnvironment());
  runApp(MorphHealthApp(store: store));
}

class MorphHealthApp extends StatefulWidget {
  final AppStore store;

  const MorphHealthApp({super.key, required this.store});

  @override
  State<MorphHealthApp> createState() => _MorphHealthAppState();
}

class _MorphHealthAppState extends State<MorphHealthApp> with TickerProviderStateMixin {
  bool _booted = false;

  @override
  void initState() {
    super.initState();
    widget.store.init().then((_) => setState(() => _booted = true));
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.store.data;
    final settingsLocale = data.settings.locale;
    final effectiveLocaleCode = settingsLocale == 'system' ? WidgetsBinding.instance.platformDispatcher.locale.languageCode : settingsLocale;
    final l10n = L10n(effectiveLocaleCode);
    final systemLocale = WidgetsBinding.instance.platformDispatcher.locale;
    final locale = settingsLocale == 'system' ? systemLocale : Locale(effectiveLocaleCode);
    return MaterialApp(
      title: 'MorphHealth',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light().copyWith(extensions: [L10nTheme(l10n)]),
      darkTheme: AppTheme.dark().copyWith(extensions: [L10nTheme(l10n)]),
      themeMode: ThemeMode.system,
      locale: locale,
      supportedLocales: const [Locale('de'), Locale('en')],
      home: StoreProvider(
        store: widget.store,
        child: _BootScreen(
          store: widget.store,
          booted: _booted,
          onRetry: () {
            widget.store.init().then((_) => setState(() => _booted = true));
          },
        ),
      ),
    );
  }
}

class _BootScreen extends StatelessWidget {
  final AppStore store;
  final bool booted;
  final VoidCallback onRetry;

  const _BootScreen({required this.store, required this.booted, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    if (!booted) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (store.initError != null) {
      return Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, size: 48),
                const SizedBox(height: 16),
                Text(
                  'Datenzugriff fehlgeschlagen',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(store.initError ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 20),
                FilledButton(onPressed: onRetry, child: const Text('Erneut versuchen')),
              ],
            ),
          ),
        ),
      );
    }
    return const MainShell();
  }
}

/// Hauptnavigation: Übersicht, Ernährung, Zyklus, Gewicht, Symptome.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const tabs = [
      ('nav.overview', Icons.home_outlined),
      ('nav.nutrition', Icons.restaurant_outlined),
      ('nav.cycle', Icons.water_drop_outlined),
      ('nav.weight', Icons.monitor_weight_outlined),
      ('nav.symptoms', Icons.self_improvement_outlined),
    ];
    void openHistory() => pushScreen(context, const HistoryScreen());
    void openSettings() => pushScreen(context, const SettingsScreen());
    final screens = [
      OverviewScreen(onOpenHistory: openHistory, onOpenSettings: openSettings),
      const NutritionScreen(),
      const CycleScreen(),
      const WeightScreen(),
      const SymptomsScreen(),
    ];
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: screens,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: tabs.map((t) {
          final icon = t.$2;
          return BottomNavigationBarItem(icon: Icon(icon), label: l10n.t(t.$1));
        }).toList(),
      ),
      // Such-/Einstellungen-Buttons kommen in den einzelnen Screens (appBar).
    );
  }
}
