import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'shared.dart';
import 'entries.dart';
import 'core/nutrition.dart';
import 'core/cycle.dart';

class Mark extends StatelessWidget {
  const Mark({super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      color: forest,
      borderRadius: BorderRadius.circular(11),
    ),
    child: CustomPaint(painter: _MarkPainter()),
  );
}

class _MarkPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width / 2, s.height / 2);
    c.rotate(-math.pi * .27);
    for (var i = 0; i < 4; i++) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(s.width * .125, 0),
          width: s.width * .36,
          height: s.width * .181,
        ),
        Paint()..color = const Color(0xffd9e9bf),
      );
      c.rotate(math.pi / 2);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => false;
}

class JournalView extends StatelessWidget {
  const JournalView({
    super.key,
    required this.date,
    required this.onDate,
    required this.onArrange,
  });
  final String date;
  final ValueChanged<String> onDate;
  final VoidCallback onArrange;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t;
    final d = DateTime.parse(date);
    final today = dateKey(DateTime.now());
    final entries = journalEntries(m, on: date);
    final visible = Area.values.where((a) => a.visible(m)).toList();
    final nutrition = nutritionDay(m.doc, date);
    final totals = nutrition['totals'] as Map;
    final active = entries.where((e) => e.area == Area.cycle).firstOrNull;
    final weight = entries.where((e) => e.area == Area.weight).firstOrNull;
    final symptoms = entries.where((e) => e.area == Area.symptoms).length;
    final forecast = cycleForecast(m.doc, date);
    final mealCount = (nutrition['meals'] as List).length;
    final kcal = totals['kcal'];
    String nutritionSummary() {
      if (mealCount > 0) {
        if (kcal == null) {
          return '$mealCount ${mealCount == 1 ? t('Mahlzeit', 'meal') : t('Mahlzeiten', 'meals')}';
        }
        final partial = nutrition['knownCounts']['kcal'] < mealCount;
        return '${partial ? '≥ ' : ''}${fmt(kcal, m)} kcal';
      }
      if (entries.any((e) => e.data['kind'] == 'water')) {
        return '${fmt(totals['water'], m)} ml ${t('Wasser', 'water')}';
      }
      if (entries.any((e) => e.data['kind'] == 'caffeine')) {
        return '${fmt(totals['caffeine'], m)} mg ${t('Koffein', 'caffeine')}';
      }
      return t('Tagebuch öffnen', 'Open food diary');
    }

    final summaries = {
      Area.nutrition: nutritionSummary(),
      Area.cycle: active != null
          ? active.title(m)
          : forecast['status'] == 'estimated'
          ? '${t('Ab', 'From')} ${displayDate(context, forecast['range_start'])}'
          : t('Kalender öffnen', 'Open calendar'),
      Area.weight: weight?.title(m) ?? t('Gewicht erfassen', 'Log weight'),
      Area.symptoms: symptoms > 0
          ? '$symptoms ${t('erfasst', 'logged')}'
          : t('Symptome erfassen', 'Log symptoms'),
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t('Mein Journal', 'My journal'),
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat.MMMMEEEEd(m.en ? 'en' : 'de').format(d),
                    style: const TextStyle(color: muted, fontSize: 15),
                  ),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: t('Datum wählen', 'Choose date'),
              onPressed: () async {
                final v = await pickDay(context, date);
                if (v != null) onDate(v);
              },
              icon: const Icon(Icons.calendar_month_outlined),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: ink,
                side: const BorderSide(color: edge),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Semantics(
          container: true,
          label: t('Kalenderwoche', 'Calendar week'),
          child: Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final key = offsetDay(date, i + 1 - d.weekday),
                          day = DateTime.parse(key);
                      final selected = key == date;
                      return Semantics(
                        selected: selected,
                        button: true,
                        label: displayDate(context, key),
                        excludeSemantics: true,
                        onTap: () => onDate(key),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Material(
                            color: selected ? forest : Colors.transparent,
                            borderRadius: BorderRadius.circular(15),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(15),
                              onTap: () => onDate(key),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      DateFormat.E(
                                        m.en ? 'en' : 'de',
                                      ).format(day).replaceAll('.', ''),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: selected
                                            ? Colors.white70
                                            : muted,
                                      ),
                                    ),
                                    Text(
                                      '${day.day}',
                                      style: TextStyle(
                                        fontSize: 19,
                                        height: 1.3,
                                        fontWeight: FontWeight.w600,
                                        color: selected ? Colors.white : ink,
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.only(top: 2),
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: key == today
                                            ? (selected
                                                  ? const Color(0xffd2e7a8)
                                                  : forest)
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ),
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
        ),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            color: forest,
            image: const DecorationImage(
              image: AssetImage('assets/landscape.png'),
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(19, 16, 15, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t('Tagesprotokoll', 'Daily log'),
                  style: const TextStyle(
                    fontFamily: 'DM Serif Text',
                    fontSize: 27,
                    color: Colors.white,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  entries.isEmpty
                      ? t('Noch keine Einträge', 'No entries yet')
                      : '${entries.length} ${entries.length == 1 ? t('Eintrag', 'entry') : t('Einträge', 'entries')}',
                  style: const TextStyle(
                    color: Color(0xffedf2e8),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 15),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffe5efce),
                    foregroundColor: ink,
                    minimumSize: const Size(100, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  icon: const Icon(Icons.add, size: 18),
                  onPressed: () => addEntry(context, date),
                  label: Text(t('Eintrag erfassen', 'Add entry')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                t('Meine Bereiche', 'My areas'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.tune, size: 21),
              tooltip: t('Bereiche anpassen', 'Customize areas'),
              onPressed: onArrange,
            ),
          ],
        ),
        LayoutBuilder(
          builder: (c, constraints) {
            final gap = 10.0;
            final count = constraints.maxWidth > 670
                ? 4
                : constraints.maxWidth < 270 ||
                      MediaQuery.textScalerOf(c).scale(16) > 26
                ? 1
                : 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final a in visible)
                  SizedBox(
                    width: (constraints.maxWidth - gap * (count - 1)) / count,
                    child: Material(
                      color: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                        side: const BorderSide(color: edge),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => openPage(context, a.screen(date)),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(13, 13, 11, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  IconTile(a, size: 35),
                                  const Icon(
                                    Icons.arrow_outward,
                                    size: 16,
                                    color: muted,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              Text(
                                a.label(m),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                summaries[a]!,
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        if (visible.isEmpty)
          TextButton(
            onPressed: onArrange,
            child: Text(t('Bereiche auswählen', 'Choose areas')),
          ),
        const SizedBox(height: 14),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(t('Gemeinsames Tagesdetail', 'Combined day view')),
            subtitle: Text(displayDate(context, date)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => openPage(context, DayPage(date: date)),
          ),
        ),
      ],
    );
  }
}

class DayPage extends StatefulWidget {
  const DayPage({super.key, required this.date});
  final String date;
  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  late String date = widget.date;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t;
    final changes = journalEntries(m, on: date);
    final nutrition = nutritionDay(m.doc, date);
    final totals = nutrition['totals'] as Map;
    final mealCount = (nutrition['meals'] as List).length;
    return Scaffold(
      appBar: AppBar(title: Text(t('Tagesdetail', 'Day details'))),
      floatingActionButton: FloatingActionButton(
        onPressed: () => addEntry(context, date),
        tooltip: t('Eintrag erfassen', 'Add entry'),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: t('Vorheriger Tag', 'Previous day'),
                icon: const Icon(Icons.chevron_left),
                onPressed: () => setState(() => date = offsetDay(date, -1)),
              ),
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final v = await pickDay(context, date);
                    if (v != null && mounted) setState(() => date = v);
                  },
                  child: Text(displayDate(context, date)),
                ),
              ),
              IconButton(
                tooltip: t('Nächster Tag', 'Next day'),
                icon: const Icon(Icons.chevron_right),
                onPressed: () => setState(() => date = offsetDay(date, 1)),
              ),
            ],
          ),
          for (final a in Area.values) ...[
            const SizedBox(height: 9),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    leading: IconTile(a),
                    title: Text(
                      a.label(m),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openPage(context, a.screen(date)),
                  ),
                  if (a == Area.nutrition && changes.any((e) => e.area == a))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(15, 0, 15, 9),
                      child: Text(
                        ['kcal', 'protein', 'carbs', 'fat', 'water', 'caffeine']
                            .where((k) => totals[k] != null)
                            .map((k) {
                              final unit = {
                                'kcal': 'kcal',
                                'protein': 'g',
                                'carbs': 'g',
                                'fat': 'g',
                                'water': 'ml',
                                'caffeine': 'mg',
                              }[k];
                              final label = {
                                'kcal': '',
                                'protein': ' ${t('Protein', 'protein')}',
                                'carbs': ' ${t('KH', 'carbs')}',
                                'fat': ' ${t('Fett', 'fat')}',
                                'water': ' ${t('Wasser', 'water')}',
                                'caffeine': ' ${t('Koffein', 'caffeine')}',
                              }[k];
                              final partial =
                                  k != 'water' &&
                                  nutrition['knownCounts'][k] < mealCount;
                              return '${partial ? t('mind. ', 'at least ') : ''}${fmt(totals[k], m)} $unit$label';
                            })
                            .join(' · '),
                      ),
                    ),
                  if (changes.every((e) => e.area != a))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
                      child: Text(
                        t('Keine Einträge', 'No entries'),
                        style: const TextStyle(color: muted),
                      ),
                    ),
                  for (final e in changes.where((e) => e.area == a))
                    EntryTile(e),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
