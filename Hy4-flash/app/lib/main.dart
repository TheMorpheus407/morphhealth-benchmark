import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'ui/app_state.dart';
import 'ui/cycle.dart';
import 'ui/nutrition.dart';
import 'ui/overview.dart';
import 'ui/symptoms.dart';
import 'ui/weight.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MorphHealthApp());
}

class MorphHealthApp extends StatefulWidget {
  const MorphHealthApp({super.key});

  @override
  State<MorphHealthApp> createState() => _MorphHealthAppState();
}

class _MorphHealthAppState extends State<MorphHealthApp> {
  final AppState state = AppState();
  bool ready = false;
  String? startupError;

  @override
  void initState() {
    super.initState();
    state.initialize().then((_) {
      if (mounted) setState(() => ready = true);
    }).catchError((error) {
      if (mounted) setState(() => startupError = error.toString());
    });
  }

  @override
  Widget build(BuildContext context) {
    if (startupError != null) {
      return MaterialApp(
        home: Scaffold(
          body: Center(child: Text('Startup error: $startupError')),
        ),
      );
    }
    if (!ready) {
      return const MaterialApp(
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final l = state.l10n;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          locale: Locale(state.settings.locale),
          supportedLocales: const [Locale('de'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF2E7D6B),
              brightness: Brightness.light,
            ),
            visualDensity: VisualDensity.adaptivePlatformDensity,
            appBarTheme: const AppBarTheme(centerTitle: false),
            navigationBarTheme: NavigationBarThemeData(
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            ),
          ),
          home: Scaffold(
            body: switch (state.navIndex) {
              0 => OverviewScreen(state: state),
              1 => NutritionScreen(state: state),
              2 => CycleScreen(state: state),
              3 => WeightScreen(state: state),
              _ => SymptomScreen(state: state),
            },
            bottomNavigationBar: NavigationBar(
              selectedIndex: state.navIndex,
              onDestinationSelected: state.setNav,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.dashboard_outlined),
                  selectedIcon: const Icon(Icons.dashboard),
                  label: l.t('navOverview'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: const Icon(Icons.restaurant_menu),
                  label: l.t('navNutrition'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.calendar_month_outlined),
                  selectedIcon: const Icon(Icons.calendar_month),
                  label: l.t('navCycle'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.monitor_weight_outlined),
                  selectedIcon: const Icon(Icons.monitor_weight),
                  label: l.t('navWeight'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.healing_outlined),
                  selectedIcon: const Icon(Icons.healing),
                  label: l.t('navSymptoms'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

