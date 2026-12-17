import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'nutrition.dart';
import 'trackers.dart';
import 'shared.dart';

enum Area {
  nutrition(
    'Ernährung',
    'Nutrition',
    Icons.restaurant_outlined,
    Color(0xFFDEEBCA),
    Color(0xFF406239),
  ),
  cycle(
    'Zyklus',
    'Cycle',
    Icons.spa_outlined,
    Color(0xFFF2DFDA),
    Color(0xFF924F4E),
  ),
  weight(
    'Gewicht',
    'Weight',
    Icons.monitor_weight_outlined,
    Color(0xFFDFE9EE),
    Color(0xFF4D697F),
  ),
  symptoms(
    'Symptome',
    'Symptoms',
    Icons.graphic_eq_rounded,
    Color(0xFFF4E8CE),
    Color(0xFF8C662F),
  );

  const Area(this.de, this.en, this.icon, this.tint, this.color);
  final String de, en;
  final IconData icon;
  final Color tint, color;
  String label(AppModel m) => m.t(de, en);
  Widget screen(String date) => switch (this) {
    Area.nutrition => NutritionPage(date: date),
    Area.cycle => CyclePage(date: date),
    Area.weight => WeightPage(date: date),
    Area.symptoms => SymptomPage(date: date),
  };
  bool visible(AppModel m) => m.settings['visible']?[name] != false;
}

final _formats = <(String, int), NumberFormat>{};
String fmt(num n, AppModel m, {int decimals = 1}) {
  int precision = n == n.truncate() ? 0 : decimals;
  if (n != 0 && n.abs() < 0.1) precision = 4;
  if (n != 0 && n.abs() < 0.0001) {
    return n.toStringAsPrecision(2).replaceAll('.', m.en ? '.' : ',');
  }
  final locale = m.en ? 'en' : 'de';
  final format = _formats.putIfAbsent(
    (locale, precision),
    () => NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: precision,
    )..minimumFractionDigits = 0,
  );
  return format.format(n);
}

String weightDisplay(num kg, AppModel m) {
  final lb = m.settings['weightUnit'] == 'lb';
  return '${fmt(lb ? kg / 0.45359237 : kg, m)} ${lb ? 'lb' : 'kg'}';
}

String flowLabel(String? value, AppModel m) => switch (value) {
  'spotting' => m.t('Spotting', 'Spotting'),
  'light' => m.t('Leicht', 'Light'),
  'heavy' => m.t('Stark', 'Heavy'),
  _ => m.t('Mittel', 'Medium'),
};
String mealLabel(String? value, AppModel m) => switch (value) {
  'breakfast' => m.t('Frühstück', 'Breakfast'),
  'lunch' => m.t('Mittagessen', 'Lunch'),
  'dinner' => m.t('Abendessen', 'Dinner'),
  _ => 'Snack',
};

class JournalEntry {
  JournalEntry(this.collection, this.area, this.data);
  final String collection;
  final Area area;
  final Document data;
  String get date => data['date'];
  String get time => data['time'] ?? '';
  String end(String today) => collection == 'periods'
      ? data['end'] ?? (date.compareTo(today) > 0 ? date : today)
      : date;
  String title(AppModel m) => switch (collection) {
    'meals' => data['food']['name'],
    'drinks' =>
      data['kind'] == 'water'
          ? m.t('Wasser', 'Water')
          : m.t('Koffein', 'Caffeine'),
    'weights' => weightDisplay(data['kg'], m),
    'periods' =>
      data['flow'] == 'spotting'
          ? m.t('Spotting', 'Spotting')
          : m.t('Periode', 'Period'),
    _ => data['name'],
  };
  String detail(AppModel m) => switch (collection) {
    'meals' =>
      "${mealLabel(data['meal'], m)} · ${fmt(data['amount'], m)} ${data['unit'] == 'portion' ? m.t('Port.', 'serv.') : data['unit']}",
    'drinks' =>
      "${fmt(data['amount'], m)} ${data['kind'] == 'water' ? 'ml' : 'mg'}",
    'weights' => area.label(m),
    'periods' => data['flow'] == 'spotting' ? '' : flowLabel(data['flow'], m),
    _ => "${m.t('Intensität', 'Intensity')} ${data['intensity']}/10",
  };
  String terms(AppModel m) {
    final food = collection == 'meals' ? data['food'] as Map : null;
    return [
      title(m),
      detail(m),
      area.label(m),
      data['note'],
      if (collection == 'periods') data['end'] ?? m.t('offen', 'ongoing'),
      food?['brand'],
      food?['barcode'],
      date,
      time,
    ].whereType<String>().join(' ').toLowerCase();
  }

  Future<void> edit(BuildContext c) => area == Area.nutrition
      ? editNutrition(c, collection, data)
      : editTracker(c, collection, data);
}

const collectionAreas = {
  'meals': Area.nutrition,
  'drinks': Area.nutrition,
  'weights': Area.weight,
  'periods': Area.cycle,
  'symptoms': Area.symptoms,
};
List<JournalEntry> journalEntries(AppModel m, {String? on}) {
  final today = dateKey(DateTime.now());
  return [
    for (final c in collectionAreas.entries)
      for (final row in m.rows(c.key))
        if (on == null ||
            row['date'] == on ||
            (c.key == 'periods' &&
                (row['date'] as String).compareTo(on) <= 0 &&
                ((row['end'] ?? today) as String).compareTo(on) >= 0))
          JournalEntry(c.key, c.value, row),
  ]..sort((a, b) {
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    final byTime = b.time.compareTo(a.time);
    return byTime != 0
        ? byTime
        : (b.data['id'] as String).compareTo(a.data['id']);
  });
}

class IconTile extends StatelessWidget {
  const IconTile(this.area, {super.key, this.size = 42});
  final Area area;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: area.tint,
      borderRadius: BorderRadius.circular(size * .33),
    ),
    child: Icon(area.icon, color: area.color, size: size * .56),
  );
}

class EntryTile extends StatelessWidget {
  const EntryTile(this.entry, {super.key, this.withDate = false});
  final JournalEntry entry;
  final bool withDate;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    final subtitle = <String>[entry.detail(m)];
    if (entry.collection == 'periods') {
      final start = displayDate(context, entry.date);
      final end = entry.data['end'] as String?;
      subtitle.add(
        end == null
            ? '$start · ${m.t('offen', 'ongoing')}'
            : end == entry.date
            ? start
            : '$start – ${displayDate(context, end)}',
      );
    } else if (withDate) {
      subtitle.add(displayDate(context, entry.date));
    }
    if (entry.time.isNotEmpty) subtitle.add(entry.time);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      leading: IconTile(entry.area, size: 38),
      title: Text(entry.title(m)),
      subtitle: Text(subtitle.where((s) => s.isNotEmpty).join(' · ')),
      trailing: const Icon(Icons.chevron_right, size: 19),
      onTap: () => entry.edit(context),
    );
  }
}

void openPage(BuildContext context, Widget page) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
}

Future<void> addEntry(BuildContext context, String date) async {
  final m = AppModel.of(context);
  final choices = [
    (
      'meals',
      Area.nutrition,
      Icons.restaurant_outlined,
      m.t('Lebensmittel', 'Food'),
    ),
    (
      'drinks',
      Area.nutrition,
      Icons.water_drop_outlined,
      m.t('Wasser', 'Water'),
    ),
    (
      'caffeine',
      Area.nutrition,
      Icons.coffee_outlined,
      m.t('Koffein', 'Caffeine'),
    ),
    ('periods', Area.cycle, Area.cycle.icon, m.t('Periode', 'Period')),
    ('weights', Area.weight, Area.weight.icon, Area.weight.label(m)),
    ('symptoms', Area.symptoms, Area.symptoms.icon, m.t('Symptom', 'Symptom')),
  ];
  final choice = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.t('Eintrag erfassen', 'Add entry'),
                style: Theme.of(c).textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              for (final (key, area, icon, label) in choices)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: area.tint,
                    foregroundColor: area.color,
                    child: Icon(icon),
                  ),
                  title: Text(label),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.pop(c, key),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  if (choice == 'meals') {
    await addMeal(context, date);
  } else if (choice == 'drinks' || choice == 'caffeine') {
    await addDrink(context, date, caffeine: choice == 'caffeine');
  } else {
    await addTracker(context, choice, date);
  }
}
