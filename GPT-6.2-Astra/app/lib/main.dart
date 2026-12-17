import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'shared.dart';
import 'journal.dart';
import 'entries.dart';
import 'settings.dart';
import 'history.dart';
import 'transfer.dart';
import 'trends.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: paper,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const Boot());
}

class Boot extends StatefulWidget {
  const Boot({super.key});
  @override
  State<Boot> createState() => _BootState();
}

class _BootState extends State<Boot> {
  late Future<AppModel> pending = _load();
  Future<AppModel> _load() async {
    final config =
        jsonDecode(await rootBundle.loadString('assets/food.json')) as Map;
    return AppModel(
      await AndroidVault.load(),
      AndroidVault.save,
      foodBase: config['food_api_base_url'],
      foodAgent: config['food_api_user_agent'],
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<AppModel>(
    future: pending,
    builder: (context, snap) {
      if (snap.hasData) return JournalApp(model: snap.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: journalTheme(),
        home: Scaffold(
          body: Center(
            child: snap.hasError
                ? Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.lock_outline, size: 38),
                        const Text(
                          'Journal konnte nicht geöffnet werden.\nCould not open journal.',
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => setState(() => pending = _load()),
                          child: const Text('Erneut versuchen / Retry'),
                        ),
                      ],
                    ),
                  )
                : const CircularProgressIndicator(),
          ),
        ),
      );
    },
  );
}

class JournalApp extends StatelessWidget {
  const JournalApp({super.key, required this.model});
  final AppModel model;
  @override
  Widget build(BuildContext context) => ModelScope(
    model: model,
    child: Builder(
      builder: (c) {
        final m = AppModel.of(c);
        return MaterialApp(
          title: 'MorphHealth',
          debugShowCheckedModeBanner: false,
          theme: journalTheme(),
          locale: Locale(m.en ? 'en' : 'de'),
          supportedLocales: const [Locale('de'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: JournalShell(key: ValueKey(m.replacementCount)),
        );
      },
    ),
  );
}

class JournalShell extends StatefulWidget {
  const JournalShell({super.key, this.now = DateTime.now});
  final DateTime Function() now;
  @override
  State<JournalShell> createState() => _JournalShellState();
}

class _JournalShellState extends State<JournalShell>
    with WidgetsBindingObserver {
  int tab = 0;
  final visited = <int>{0};
  late String today;
  late String date;
  Timer? midnight;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    today = date = dateKey(widget.now());
    _syncDay();
  }

  void _syncDay() {
    final now = widget.now();
    final newDay = dateKey(now);
    if (today != newDay) {
      setState(() {
        if (date == today) date = newDay;
        today = newDay;
      });
    }
    midnight?.cancel();
    midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _syncDay,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncDay();
    } else {
      midnight?.cancel();
    }
  }

  @override
  void dispose() {
    midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _openTab(int next) {
    if (tab == next) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      visited.add(next);
      tab = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = AppModel.of(context).t;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        toolbarHeight: 62,
        title: const Row(
          children: [
            Mark(),
            SizedBox(width: 9),
            Flexible(
              child: Text(
                'MorphHealth',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 19,
                  fontFamily: 'DM Sans',
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.6,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: t('Einstellungen', 'Settings'),
            onPressed: () => openPage(context, const SettingsPage()),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: IndexedStack(
          index: tab,
          children: [
            JournalView(
              date: date,
              onDate: (d) => setState(() => date = d),
              onArrange: () =>
                  openPage(context, const SettingsPage(areasOnly: true)),
            ),
            if (visited.contains(1))
              TrendsView(date: date, onDate: (d) => setState(() => date = d))
            else
              const SizedBox.shrink(),
            if (visited.contains(2))
              const HistoryView()
            else
              const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: edge)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: _openTab,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded),
              label: t('Journal', 'Journal'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.show_chart_rounded),
              label: t('Verlauf', 'Trends'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.history_rounded),
              label: t('Historie', 'History'),
            ),
          ],
        ),
      ),
    );
  }
}
