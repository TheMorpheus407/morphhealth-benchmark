import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/domain.dart';
import '../core/food.dart';
import '../core/storage.dart';

export '../core/domain.dart';
export '../core/food.dart';

const ink = Color(0xff24372d);
const quietInk = Color(0xff4f6056);
const canvasColor = Color(0xfff6f5ef);
const panelColor = Color(0xfffffdf7);
const green = Color(0xff2c553f);
const paleGreen = Color(0xffe1ead5);
const paleRose = Color(0xfff3e0e0);
const paleGold = Color(0xfff4e8c7);
const paleLilac = Color(0xffe9e3f1);

const localChannel = MethodChannel('morphhealth/local');
final _random = Random.secure();

String newId() => List.generate(
  16,
  (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();

class AppState extends ChangeNotifier {
  AppState(this.store, this.food, Json document) : _doc = document {
    _index();
  }

  final EncryptedStore store;
  final FoodClient food;
  Json _doc;
  Json get doc => _doc;
  Json get settings => _doc['settings'] as Json;

  String _date = dayString(DateTime.now());
  String get date => _date;
  String get today => dayString(DateTime.now());

  Future<void> _lastWrite = Future.value();
  final Map<String, List<Json>> _rows = {};
  final Map<String, Map<String, List<Json>>> _byDay = {};
  int revision = 0;

  static Future<AppState> open() async {
    final native = await localChannel.invokeMapMethod<String, dynamic>(
      'openStore',
    );
    final key = native!['key'] as Uint8List;
    final store = EncryptedStore(Directory(native['path'] as String), key);
    const url = String.fromEnvironment(
      'FOOD_BASE_URL',
      defaultValue: 'https://world.openfoodfacts.org',
    );
    const userAgent = String.fromEnvironment(
      'FOOD_USER_AGENT',
      defaultValue: 'MorphHealth/1.0 (local Android diary)',
    );
    return AppState(
      store,
      FoodClient(baseUrl: url, userAgent: userAgent),
      await store.read(),
    );
  }

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  void _index() {
    _rows.clear();
    _byDay.clear();
    for (final key in [
      'foods',
      'entries',
      'drinks',
      'periods',
      'weights',
      'symptoms',
    ]) {
      final list = (_doc[key] as List).cast<Json>();
      _rows[key] = list;
      if (key == 'foods' || key == 'periods') continue;
      final days = <String, List<Json>>{};
      for (final item in list) {
        (days[item['date'] as String] ??= []).add(item);
      }
      _byDay[key] = days;
    }
  }

  List<Json> rows(String section) => _rows[section] ?? const [];
  List<Json> onDay(String section, String date) =>
      _byDay[section]?[date] ?? const [];

  Json dayNutrition(String date) => nutritionDay({
    ...doc,
    'entries': onDay('entries', date),
    'drinks': onDay('drinks', date),
  }, date);

  void setDate(String date) {
    if (_date == date) return;
    _date = date;
    notifyListeners();
  }

  Future<void> _change(Json Function() change) {
    final next = _lastWrite.then((_) async {
      final replacement = change();
      await store.write(replacement);
      _doc = replacement;
      _index();
      revision++;
      notifyListeners();
    });
    _lastWrite = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<void> replace(Json document) => _change(() => document);

  Future<void> put(String section, Json record) => _change(() {
    final list = [...rows(section)];
    final index = list.indexWhere((item) => item['id'] == record['id']);
    if (index < 0) {
      list.add(record);
    } else {
      list[index] = record;
    }
    return {...doc, section: list};
  });

  Future<void> remove(String section, String id) => _change(
    () => {
      ...doc,
      section: rows(section).where((item) => item['id'] != id).toList(),
      if (section == 'foods')
        'settings': {
          ...settings,
          'favoriteFoodIds': (settings['favoriteFoodIds'] as List)
              .where((favorite) => favorite != id)
              .toList(),
        },
    },
  );

  Future<void> setSettings(Json patch) => _change(
    () => {
      ...doc,
      'settings': {...settings, ...patch},
    },
  );
  Future<void> setAreaVisibility(String area, bool visible) => _change(
    () => {
      ...doc,
      'settings': {
        ...settings,
        'show': {...settings['show'] as Json, area: visible},
      },
    },
  );

  Future<void> toggleFavorite(Json food) => _change(() {
    final id = food['id'] as String;
    final favorites = (settings['favoriteFoodIds'] as List)
        .cast<String>()
        .toSet();
    final foods = rows('foods');
    var updatedFoods = foods;
    if (!favorites.remove(id)) {
      favorites.add(id);
      if (!foods.any((item) => item['id'] == id)) {
        updatedFoods = [...foods, food];
      }
    }
    return {
      ...doc,
      'foods': updatedFoods,
      'settings': {...settings, 'favoriteFoodIds': favorites.toList()},
    };
  });
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
}

bool english(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'en';

String tr(BuildContext context, String de, String en) =>
    english(context) ? en : de;

String displayDate(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatShortDate(DateTime.parse(day));

String fullDate(BuildContext context, String day) =>
    MaterialLocalizations.of(context).formatFullDate(DateTime.parse(day));

String shiftDay(String day, int days) =>
    dayString(DateTime.parse('${day}T00:00:00Z').add(Duration(days: days)));

bool canShiftDay(String day, int delta) =>
    (delta >= 0 || day != '0001-01-01') && (delta <= 0 || day != '9999-12-31');

Future<String?> pickDay(BuildContext context, String date) async {
  final value = await showDatePicker(
    context: context,
    initialDate: DateTime.parse(date),
    firstDate: DateTime(1),
    lastDate: DateTime(9999, 12, 31),
  );
  return value == null ? null : dayString(value);
}

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
  bool destructive = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(tr(dialog, 'Abbrechen', 'Cancel')),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialog).colorScheme.error,
                  )
                : null,
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

String number(BuildContext context, num value, {int digits = 1}) {
  final fixed = value.toStringAsFixed(digits);
  final concise = fixed.contains('.')
      ? fixed.replaceFirst(RegExp(r'\.?0+$'), '')
      : fixed;
  return english(context) ? concise : concise.replaceFirst('.', ',');
}

class DayBar extends StatelessWidget {
  const DayBar({super.key, this.onOpenDay});

  final VoidCallback? onOpenDay;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final date = state.date;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xffdce0d5)),
        borderRadius: BorderRadius.circular(18),
        color: panelColor,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: tr(context, 'Vorheriger Tag', 'Previous day'),
            onPressed: canShiftDay(date, -1)
                ? () => state.setDate(shiftDay(date, -1))
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: () async {
                final day = await pickDay(context, date);
                if (day != null) state.setDate(day);
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 16),
              label: Text(
                date == state.today
                    ? '${tr(context, 'Heute', 'Today')} · ${displayDate(context, date)}'
                    : displayDate(context, date),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          IconButton(
            tooltip: tr(context, 'Nächster Tag', 'Next day'),
            onPressed: canShiftDay(date, 1)
                ? () => state.setDate(shiftDay(date, 1))
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
          if (onOpenDay != null)
            IconButton(
              tooltip: tr(context, 'Tagesdetail öffnen', 'Open day details'),
              onPressed: onOpenDay,
              icon: const Icon(Icons.open_in_new, size: 18),
            ),
        ],
      ),
    );
  }
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            if (subtitle != null)
              Text(subtitle!, style: const TextStyle(color: quietInk)),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? description;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: green),
          const SizedBox(height: 10),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(description!, style: const TextStyle(color: quietInk)),
          ],
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    ),
  );
}

class Area {
  const Area(this.key, this.de, this.en, this.icon, this.color);
  final String key;
  final String de;
  final String en;
  final IconData icon;
  final Color color;
  String title(BuildContext context) => tr(context, de, en);
}

const areas = [
  Area(
    'nutrition',
    'Ernährung',
    'Nutrition',
    Icons.restaurant_outlined,
    paleGold,
  ),
  Area('cycle', 'Zyklus', 'Cycle', Icons.water_drop_outlined, paleRose),
  Area('weight', 'Gewicht', 'Weight', Icons.monitor_weight_outlined, paleGreen),
  Area('symptoms', 'Symptome', 'Symptoms', Icons.spa_outlined, paleLilac),
];

const pagePadding = EdgeInsets.fromLTRB(20, 12, 20, 28);
