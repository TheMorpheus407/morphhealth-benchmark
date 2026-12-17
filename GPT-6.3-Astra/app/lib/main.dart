import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';

import 'cycle.dart';
import 'cycle_ui.dart';
import 'food_ui.dart';
import 'history.dart';
import 'observations.dart';
import 'settings.dart';
import 'trends.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = AndroidStorage();
  try {
    runApp(MorphHealth(Journal(await storage.load(), storage: storage)));
  } catch (_) {
    runApp(_Recovery(storage));
  }
}

class _Recovery extends StatelessWidget {
  final AndroidStorage storage;
  const _Recovery(this.storage);
  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Text(
              'MorphHealth',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            const Text(
              'Tagebuch kann nicht geöffnet werden. Bitte entsperre das Gerät und versuche es erneut.\n\nUnable to open the diary. Unlock your device and try again.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: main,
              child: const Text('Erneut versuchen / Retry'),
            ),
            Builder(
              builder: (ctx) => TextButton(
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: ctx,
                    builder: (ctx) => AlertDialog(
                      title: const Text(
                        'Alle Daten löschen? / Erase all data?',
                      ),
                      content: const Text(
                        'Nicht rückgängig zu machen. / This cannot be undone.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Abbrechen / Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Löschen / Erase'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    try {
                      await storage.erase();
                    } catch (_) {}
                    await main();
                  }
                },
                child: const Text('Zurücksetzen / Reset'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: teal).copyWith(
    primary: teal,
    onPrimary: Colors.white,
    secondary: teal,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: const Color(0xff829792),
    outlineVariant: line,
    secondaryContainer: const Color(0xffcceee4),
    onSecondaryContainer: const Color(0xff004d41),
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  final theme = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: paper,
  );
  return theme.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: TextStyle(
        color: ink,
        fontWeight: FontWeight.w700,
        fontSize: 22,
        letterSpacing: -.6,
      ),
    ),
    textTheme: theme.textTheme.apply(bodyColor: ink, displayColor: ink),
    navigationBarTheme: const NavigationBarThemeData(
      height: 74,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Color(0xffcceee4),
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    dividerColor: line,
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        side: const BorderSide(color: Color(0xffa4bfba)),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xff97aca8)),
      ),
    ),
    chipTheme: theme.chipTheme.copyWith(
      side: const BorderSide(color: line),
      backgroundColor: Colors.white,
    ),
  );
}

class MorphHealth extends StatelessWidget {
  final Journal journal;
  final Widget Function(BuildContext, Widget?)? builder;
  const MorphHealth(this.journal, {super.key, this.builder});
  @override
  Widget build(BuildContext context) => JournalScope(
    journal: journal,
    child: Builder(
      builder: (ctx) {
        final j = Journal.of(ctx);
        return MaterialApp(
          title: 'MorphHealth',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messages,
          theme: buildTheme(),
          locale: Locale(j.settings['language']),
          supportedLocales: const [Locale('de'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: builder,
          home: _Shell(key: ValueKey(j.revision)),
        );
      },
    ),
  );
}

class _Shell extends StatefulWidget {
  const _Shell({super.key});
  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> with WidgetsBindingObserver {
  int tab = 0;
  String metric = 'nutrition';
  String today = iso(DateTime.now());
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  void _refresh() {
    final current = iso(DateTime.now());
    if (current != today) {
      final j = Journal.of(context);
      j.select(j.date == today ? DateTime.now() : j.day);
      today = current;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void go(int index, [String area = 'nutrition']) => setState(() {
    tab = index;
    metric = area;
  });
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final titles = [
      t('Übersicht', 'Overview'),
      t('Ernährung', 'Nutrition'),
      t('Zyklus', 'Cycle'),
      t('Verlauf', 'Trends'),
    ];
    const icons = [
      Icons.grid_view_rounded,
      Icons.restaurant_rounded,
      Icons.water_drop_outlined,
      Icons.insights_rounded,
    ];
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && tab != 0) go(0);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          title: tab == 0
              ? const Row(
                  children: [
                    Icon(Icons.spa_rounded, color: teal, size: 30),
                    SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'MorphHealth',
                          style: TextStyle(fontSize: 23, letterSpacing: -.8),
                        ),
                      ),
                    ),
                  ],
                )
              : Text(titles[tab], maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: t('Historie', 'History'),
              onPressed: () => pushPage(context, const History()),
              icon: const Icon(Icons.manage_search_rounded, size: 28),
            ),
            IconButton(
              tooltip: t('Einstellungen', 'Settings'),
              onPressed: () => pushPage(context, const Settings()),
              icon: const Icon(Icons.settings_outlined),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: switch (tab) {
            1 => const FoodTab(),
            2 => const CycleTab(),
            3 => Trends(initial: metric),
            _ => _Overview(go),
          },
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: line)),
          ),
          child: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: go,
            destinations: [
              for (int i = 0; i < 4; i++)
                NavigationDestination(icon: Icon(icons[i]), label: titles[i]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  final void Function(int, [String]) go;
  const _Overview(this.go);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final entries = j.on(j.date);
    final t = j.t;
    final visible = areas.where(j.visible);
    final filtered = entries.where((e) => j.visible(areaOf(e))).toList();
    String summary(String area) {
      final items = entries.where((e) => areaOf(e) == area);
      final first = items.firstOrNull;
      switch (area) {
        case 'weight':
          return first == null
              ? t('Gewicht eintragen', 'Log weight')
              : '${weightValue(first["kg"], j)} ${j.settings["unit"]}  ·  ${first["time"]}';
        case 'symptoms':
          return first == null
              ? t('Wie fühlst du dich?', 'How do you feel?')
              : '${first["name"]} · ${first["intensity"]}/10${items.length > 1 ? "  +${items.length - 1}" : ""}';
        case 'cycle':
          if (first != null) {
            return '${t("Blutung", "Flow")} · ${flowName(periodFlow(first, j.date), j.en)}';
          }
          if (j.settings['forecast'] &&
              j.date.compareTo(iso(DateTime.now())) <= 0) {
            final result = forecast(j.periods, j.date);
            if (result['expected'] != null && result['status'] != 'elapsed') {
              return '${t("Geschätzter Beginn", "Estimated start")} · ${displayDate(dateOf(result["expected"]), j.en, year: false)}';
            }
          }
          return t('Periodenkalender', 'Period calendar');
        default:
          if (first == null) return t('Mahlzeit oder Getränk', 'Food or drink');
          final n = nutritionDay(entries, j.date);
          final kcal = n['totals']['kcal'];
          return [
            if (kcal != null)
              '${n['missing']['kcal'] != null || n['estimated'].contains('kcal') ? "≈ " : ""}${displayNum(kcal, j.en, 1)} kcal',
            if (n['water_ml'] > 0)
              '${displayNum(n["water_ml"], j.en)} ml ${t("Wasser", "water")}',
            if (n['caffeine_mg'] > 0)
              '${displayNum(n["caffeine_mg"], j.en)} mg ${t("Koffein", "caffeine")}',
            if (kcal == null && n['water_ml'] == 0 && n['caffeine_mg'] == 0)
              t('Zum Tagebuch', 'Open diary'),
          ].join('  ·  ');
      }
    }

    void add(String a) {
      switch (a) {
        case 'nutrition':
          addMeal(context);
        case 'weight':
          addWeight(context);
        case 'symptoms':
          addSymptom(context);
        default:
          editPeriod(
            context,
            entry: entries.where((e) => e['kind'] == 'period').firstOrNull,
          );
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
      children: [
        const _Week(),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              t('Mein Tag', 'My day'),
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -.5,
              ),
            ),

            TextButton.icon(
              onPressed: () => pushPage(context, const DayDetail()),
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              iconAlignment: IconAlignment.end,
              label: Text(t('Tagesdetail', 'Day details')),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (visible.isEmpty)
          Panel(
            onTap: () => pushPage(context, const Settings()),
            child: Text(
              t('Bereiche auswählen', 'Choose sections'),
              style: const TextStyle(color: teal),
            ),
          ),
        for (final a in visible) ...[
          Panel(
            padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
            onTap: () => switch (a) {
              'nutrition' => go(1),
              'cycle' => go(2),
              _ => go(3, a),
            },
            child: Row(
              children: [
                AreaIcon(a),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        areaName(a, j.en),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        summary(a),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: muted,
                          fontSize: 14,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => add(a),
                  tooltip: '${areaName(a, j.en)} · ${t("Eintragen", "Log")}',
                  icon: Icon(
                    Icons.add_rounded,
                    color: areaColors[a]!,
                    size: 26,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (j.visible('nutrition'))
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => addDrink(context, water: true),
                  icon: const Icon(Icons.local_drink_outlined, size: 19),
                  label: Text(t('Wasser', 'Water')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => addDrink(context, water: false),
                  icon: const Icon(Icons.coffee_outlined, size: 19),
                  label: Text(t('Koffein', 'Caffeine')),
                ),
              ),
            ],
          ),
        if (filtered.isNotEmpty) ...[
          SectionTitle(t('Letzte Einträge', 'Recent entries')),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [for (final e in filtered.take(4)) EntryTile(e)],
            ),
          ),
        ],
      ],
    );
  }
}

class _Week extends StatelessWidget {
  const _Week();
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final today = iso(DateTime.now());
    final start = addDays(j.day, 1 - j.day.weekday);
    final locale = j.en ? 'en_US' : 'de_DE';
    final days = [for (int i = 0; i < 7; i++) addDays(start, i)];
    final dayTitle = j.date == today
        ? t('Heute', 'Today')
        : DateFormat.EEEE(locale).format(j.day);
    return Panel(
      color: const Color(0xff104c47),
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          const Positioned(
            right: -38,
            top: -36,
            child: ExcludeSemantics(
              child: Icon(
                Icons.spa_rounded,
                color: Color(0x136ee6c4),
                size: 210,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () async {
                          final d = await pickDate(context, j.day);
                          if (d != null) j.select(d);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(left: 9, bottom: 3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      dayTitle,
                                      style: const TextStyle(
                                        fontSize: 23,
                                        letterSpacing: -.6,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.expand_more,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                              Text(
                                DateFormat.yMMMMd(locale).format(j.day),
                                style: const TextStyle(
                                  color: Color(0xffcceee4),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (today != j.date)
                      IconButton(
                        tooltip: t('Heute', 'Today'),
                        onPressed: () => j.select(DateTime.now()),
                        icon: const Icon(Icons.today, color: Colors.white),
                      ),
                    for (final direction in [-1, 1])
                      IconButton(
                        tooltip: direction < 0
                            ? t('Woche zurück', 'Previous week')
                            : t('Woche vor', 'Next week'),
                        onPressed: validDate(iso(addDays(j.day, 7 * direction)))
                            ? () => j.select(addDays(j.day, 7 * direction))
                            : null,
                        icon: Icon(
                          direction < 0
                              ? Icons.chevron_left
                              : Icons.chevron_right,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final d in days)
                      Expanded(
                        child: !validDate(iso(d))
                            ? const SizedBox()
                            : Builder(
                                builder: (ctx) {
                                  final active = iso(d) == j.date;
                                  final has = j
                                      .on(iso(d))
                                      .any((e) => j.visible(areaOf(e)));
                                  return Semantics(
                                    selected: active,
                                    button: true,
                                    label:
                                        '${displayDate(d, j.en)}${has ? t(", mit Einträgen", ", with entries") : ""}',
                                    child: InkWell(
                                      onTap: () => j.select(d),
                                      borderRadius: BorderRadius.circular(18),
                                      child: ExcludeSemantics(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: active
                                                ? const Color(0xffc0f2d8)
                                                : null,
                                            borderRadius: BorderRadius.circular(
                                              18,
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              FittedBox(
                                                child: Text(
                                                  DateFormat.E(locale)
                                                      .format(d)
                                                      .replaceAll('.', ''),
                                                  style: TextStyle(
                                                    color: active
                                                        ? ink
                                                        : const Color(
                                                            0xffcceee4,
                                                          ),
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              FittedBox(
                                                child: Text(
                                                  '${d.day}',
                                                  style: TextStyle(
                                                    color: active
                                                        ? ink
                                                        : Colors.white,
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Container(
                                                width: 5,
                                                height: 5,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: has
                                                      ? (active
                                                            ? teal
                                                            : Colors.white)
                                                      : Colors.transparent,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
