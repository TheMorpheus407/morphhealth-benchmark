import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'tracking/tracking.dart';
import 'ui/common.dart';
import 'ui/cycle.dart';
import 'ui/dashboard.dart';
import 'ui/history.dart';
import 'ui/settings.dart';
import 'ui/trends.dart';

const _systemBars = SystemUiOverlayStyle(
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarColor: Colors.transparent,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(_systemBars);
  runApp(const MorphHealth());
}

ThemeData _theme() {
  final colors =
      ColorScheme.fromSeed(
        seedColor: green,
        brightness: Brightness.light,
        surface: panelColor,
      ).copyWith(
        primary: green,
        onPrimary: Colors.white,
        onSurface: ink,
        onSurfaceVariant: quietInk,
        outline: const Color(0xff707d70),
        outlineVariant: const Color(0xffdce0d5),
        secondaryContainer: paleGreen,
        onSecondaryContainer: ink,
      );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: canvasColor,
  );
  final text = base.textTheme.apply(bodyColor: ink, displayColor: ink);
  return base.copyWith(
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
        fontSize: 36,
        height: 1.05,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.1,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontSize: 29,
        fontWeight: FontWeight.w700,
        letterSpacing: -.7,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -.3,
      ),
      titleMedium: text.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: canvasColor,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      scrolledUnderElevation: 0,
      systemOverlayStyle: _systemBars,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: panelColor,
      surfaceTintColor: Colors.transparent,
      indicatorColor: paleGreen,
      elevation: 0,
      height: 66,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          letterSpacing: .1,
          color: states.contains(WidgetState.selected) ? green : quietInk,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w800
              : FontWeight.w500,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: panelColor,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xffe2e5d9)),
      ),
      elevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panelColor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xffaab5a7)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: panelColor),
    dividerTheme: const DividerThemeData(color: Color(0xffe0e4d9)),
  );
}

const _delegates = [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];
const _locales = [Locale('de'), Locale('en')];

class MorphHealth extends StatefulWidget {
  const MorphHealth({super.key});

  @override
  State<MorphHealth> createState() => _MorphHealthState();
}

class _MorphHealthState extends State<MorphHealth> {
  late Future<AppState> _loaded = AppState.open();

  @override
  Widget build(BuildContext context) => FutureBuilder<AppState>(
    future: _loaded,
    builder: (context, snapshot) {
      final state = snapshot.data;
      if (state != null) {
        return AppScope(
          state: state,
          child: AnimatedBuilder(
            animation: state,
            builder: (context, _) => MaterialApp(
              title: 'MorphHealth',
              debugShowCheckedModeBanner: false,
              theme: _appTheme,
              locale: Locale(state.settings['language'] as String),
              supportedLocales: _locales,
              localizationsDelegates: _delegates,
              home: const _Home(),
            ),
          ),
        );
      }
      return MaterialApp(
        title: 'MorphHealth',
        debugShowCheckedModeBanner: false,
        theme: _appTheme,
        locale: const Locale('de'),
        supportedLocales: _locales,
        localizationsDelegates: _delegates,
        home: Scaffold(
          body: Center(
            child: snapshot.hasError
                ? Padding(
                    padding: pagePadding,
                    child: Builder(
                      builder: (context) => EmptyState(
                        icon: Icons.lock_outline,
                        title: tr(
                          context,
                          'Lokale Daten konnten nicht geöffnet werden',
                          'Could not open local data',
                        ),
                        action: OutlinedButton(
                          onPressed: () =>
                              setState(() => _loaded = AppState.open()),
                          child: Text(
                            tr(context, 'Erneut versuchen', 'Try again'),
                          ),
                        ),
                      ),
                    ),
                  )
                : const CircularProgressIndicator(
                    semanticsLabel: 'MorphHealth',
                  ),
          ),
        ),
      );
    },
  );
}

final _appTheme = _theme();

class _Home extends StatefulWidget {
  const _Home();

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _selected = 0;
  final _visited = {0};

  void _select(int index) {
    setState(() {
      _selected = index;
      _visited.add(index);
    });
  }

  void _push(Widget page) =>
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));

  void _openArea(String area) {
    switch (area) {
      case 'nutrition':
        _select(1);
      case 'cycle':
        _select(2);
      case 'weight':
      case 'symptoms':
        _push(_TrackingRoute(area: area));
    }
  }

  @override
  Widget build(BuildContext context) {
    void openDay() => _push(const DayDetailPage());
    void openSettings() => _push(const SettingsPage());
    return PopScope(
      canPop: _selected == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selected != 0) _select(0);
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 20,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ColoredBox(
                  color: const Color(0xff20392d),
                  child: Image.asset(
                    'assets/mark.png',
                    width: 34,
                    height: 34,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                child: Text(
                  'MorphHealth',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.45,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: tr(context, 'Einstellungen', 'Settings'),
              onPressed: openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
            const SizedBox(width: 9),
          ],
        ),
        body: IndexedStack(
          index: _selected,
          sizing: StackFit.expand,
          children: [
            OverviewPage(
              openArea: _openArea,
              openDay: openDay,
              openSettings: openSettings,
            ),
            _visited.contains(1)
                ? NutritionPage(onTrends: () => _push(const NutritionTrends()))
                : const SizedBox.shrink(),
            _visited.contains(2)
                ? CyclePage(
                    openDay: openDay,
                    openSymptoms: () => _openArea('symptoms'),
                  )
                : const SizedBox.shrink(),
            _visited.contains(3)
                ? HistoryPage(openArea: _openArea)
                : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _selected,
          onDestinationSelected: _select,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.space_dashboard_outlined),
              selectedIcon: const Icon(Icons.space_dashboard),
              label: tr(context, 'Übersicht', 'Overview'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.restaurant_outlined),
              label: tr(context, 'Ernährung', 'Nutrition'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_today_outlined),
              selectedIcon: const Icon(Icons.calendar_month),
              label: tr(context, 'Zyklus', 'Cycle'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.manage_search),
              label: tr(context, 'Historie', 'History'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackingRoute extends StatelessWidget {
  const _TrackingRoute({required this.area});
  final String area;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(areas.firstWhere((item) => item.key == area).title(context)),
    ),
    body: SafeArea(
      top: false,
      child: area == 'weight' ? const WeightPage() : const SymptomsPage(),
    ),
  );
}
