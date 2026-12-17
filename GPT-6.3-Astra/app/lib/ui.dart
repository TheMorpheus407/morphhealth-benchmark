import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'core.dart';
import 'cycle.dart';
import 'cycle_ui.dart';
import 'food_ui.dart';
import 'journal.dart';
import 'nutrition.dart';
import 'observations.dart';

export 'package:flutter/material.dart';
export 'core.dart';
export 'journal.dart';
export 'nutrition.dart';
export 'observations.dart' show addSymptom;

const ink = Color(0xff172f38);
const muted = Color(0xff546970);
const teal = Color(0xff006e61);
const rose = Color(0xffa93c5b);
const blue = Color(0xff275f99);
const violet = Color(0xff704794);
const paper = Color(0xfff4f7f6);
const line = Color(0xffdce6e4);
const areaColors = {
  'nutrition': teal,
  'cycle': rose,
  'weight': blue,
  'symptoms': violet,
};
const areaIcons = {
  'nutrition': Icons.restaurant_rounded,
  'cycle': Icons.water_drop_outlined,
  'weight': Icons.monitor_weight_outlined,
  'symptoms': Icons.spa_outlined,
};
String areaName(String a, bool en) => switch (a) {
  'nutrition' => en ? 'Nutrition' : 'Ernährung',
  'cycle' => en ? 'Cycle' : 'Zyklus',
  'weight' => en ? 'Weight' : 'Gewicht',
  _ => en ? 'Symptoms' : 'Symptome',
};
String displayDate(DateTime d, bool en, {bool year = true}) {
  final locale = en ? 'en_US' : 'de_DE';
  return (year ? DateFormat.yMMMd(locale) : DateFormat.MMMd(locale)).format(d);
}

String displayNum(num n, bool en, [int digits = 2]) {
  final text = n != 0 && n.abs() < 0.01
      ? n.toStringAsPrecision(3)
      : fmt(n, digits);
  return en ? text : text.replaceAll('.', ',');
}

String weightValue(num kg, Journal j, [int digits = 2]) =>
    displayNum(j.settings['unit'] == 'lb' ? kg / 0.45359237 : kg, j.en, digits);
Future<DateTime?> pickDate(
  BuildContext context,
  DateTime initial, {
  DateTime? last,
}) {
  final end = last ?? DateTime(2100, 12, 31);
  final first = DateTime(1900);
  return showDatePicker(
    context: context,
    initialDate: initial.isAfter(end)
        ? end
        : initial.isBefore(first)
        ? first
        : initial,
    firstDate: first,
    lastDate: end,
  );
}

Future<String?> pickTime(BuildContext context, String time) async {
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(
      hour: int.parse(time.substring(0, 2)),
      minute: int.parse(time.substring(3)),
    ),
  );
  return t == null
      ? null
      : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

Future<T?> pushPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<T>(builder: (_) => page));
Future<bool> confirm(
  BuildContext context,
  String title,
  String message, {
  String? action,
  bool danger = false,
}) async {
  final j = Journal.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(j.t('Abbrechen', 'Cancel')),
            ),
            FilledButton(
              style: danger
                  ? FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                    )
                  : null,
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                action ??
                    (danger
                        ? j.t('Löschen', 'Delete')
                        : j.t('Weiter', 'Continue')),
              ),
            ),
          ],
        ),
      ) ??
      false;
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    return Material(
      color: color ?? Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color == null ? line : Colors.transparent),
      ),
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: ink,
              letterSpacing: -.3,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class DateStrip extends StatelessWidget {
  const DateStrip({super.key});
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final today = iso(DateTime.now()) == j.date;
    return Panel(
      padding: const EdgeInsets.all(2),
      child: Row(
        children: [
          IconButton(
            tooltip: j.t('Vortag', 'Previous day'),
            onPressed: j.date == '1900-01-01'
                ? null
                : () => j.select(addDays(j.day, -1)),
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                minimumSize: const Size(0, 48),
              ),
              onPressed: () async {
                final d = await pickDate(context, j.day);
                if (d != null) j.select(d);
              },
              icon: const Icon(Icons.calendar_today_outlined, size: 17),
              label: Text(
                [
                  if (today) j.t('Heute', 'Today'),
                  displayDate(j.day, j.en, year: !today),
                ].join(' · '),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          if (!today)
            IconButton(
              tooltip: j.t('Heute', 'Today'),
              onPressed: () => j.select(DateTime.now()),
              icon: const Icon(Icons.today, color: teal),
            ),
          IconButton(
            tooltip: j.t('Folgetag', 'Next day'),
            onPressed: j.date == '2100-12-31'
                ? null
                : () => j.select(addDays(j.day, 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class AreaIcon extends StatelessWidget {
  final String area;
  final IconData? icon;
  const AreaIcon(this.area, {super.key, this.icon});
  @override
  Widget build(BuildContext context) {
    final color = areaColors[area]!;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon ?? areaIcons[area], color: color, size: 23),
    );
  }
}

void editEntry(BuildContext context, Json entry) {
  switch (entry['kind']) {
    case 'weight' || 'symptom':
      editObservation(context, entry);
    case 'period':
      editPeriod(context, entry: entry);
    default:
      editFoodEntry(context, entry);
  }
}

(String, String) entryText(Json e, Journal j) {
  final t = j.t;
  String n(num v) => displayNum(v, j.en, 4);
  switch (e['kind']) {
    case 'meal':
      final unit = e['unit'] == 'serving'
          ? (e['amount'] == 1
                ? t('Portion', 'serving')
                : t('Portionen', 'servings'))
          : e['unit'];
      final kcal = mealNutrients(e)['kcal'];
      return (
        e['food']['name'] as String,
        [
          mealName(e['meal'], j.en),
          '${n(e["amount"])} $unit',
          if (kcal != null) '${displayNum(kcal, j.en, 1)} kcal',
        ].join(' · '),
      );
    case 'weight':
      return (
        '${weightValue(e["kg"], j)} ${j.settings["unit"]}',
        t('Gewicht', 'Weight'),
      );
    case 'symptom':
      return (
        '${e["name"]} · ${e["intensity"]}/10',
        e['note'] == '' ? t('Symptom', 'Symptom') : e['note'] as String,
      );
    case 'water':
      return (t('Wasser', 'Water'), '${n(e["amount"])} ml');
    case 'caffeine':
      return (t('Koffein', 'Caffeine'), '${n(e["amount"])} mg');
    default:
      final start = displayDate(dateOf(e['date']), j.en);
      final end = e['end'] == null
          ? t('laufend', 'ongoing')
          : displayDate(dateOf(e['end']), j.en);
      final flow = flowName(
        periodFlow(e, isOn(e, j.date) ? j.date : e['date']),
        j.en,
      );
      return (
        '${t("Periode", "Period")} · $flow',
        '$start – $end${e["note"] == "" ? "" : " · ${e["note"]}"}',
      );
  }
}

class EntryTile extends StatelessWidget {
  final Json entry;
  final bool withDate;
  const EntryTile(this.entry, {super.key, this.withDate = false});
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final (label, info) = entryText(entry, j);
    final isPeriod = entry['kind'] == 'period';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: AreaIcon(
        areaOf(entry),
        icon: switch (entry['kind']) {
          'water' => Icons.local_drink_outlined,
          'caffeine' => Icons.coffee_outlined,
          _ => null,
        },
      ),
      title: Text(
        label,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        [
          if (withDate && !isPeriod) displayDate(dateOf(entry['date']), j.en),
          if (!isPeriod) entry['time'],
          info,
        ].join(' · '),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: muted),
      ),
      trailing: const Icon(Icons.chevron_right, size: 19, color: muted),
      onTap: () => editEntry(context, entry),
    );
  }
}
