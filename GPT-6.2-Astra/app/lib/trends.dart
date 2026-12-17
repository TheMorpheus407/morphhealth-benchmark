import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'core/nutrition.dart';
import 'shared.dart';
import 'entries.dart';
import 'journal.dart';

class _DayValue {
  const _DayValue([this.value, this.missingFoods = 0]);
  final num? value;
  final int missingFoods;
  bool get partial => value != null && missingFoods > 0;

  String label(AppModel m, String unit) {
    if (value == null) {
      return missingFoods > 0
          ? m.t('Keine Nährwertangabe', 'Nutrient data unavailable')
          : m.t('Kein Eintrag', 'No entry');
    }
    final displayUnit = value == 1 && unit == m.t('Einträge', 'entries')
        ? m.t('Eintrag', 'entry')
        : unit;
    final amount = '${fmt(value!, m, decimals: 2)} $displayUnit';
    return partial ? '$amount · ${m.t('Teilsumme', 'Partial total')}' : amount;
  }
}

class TrendsView extends StatefulWidget {
  const TrendsView({super.key, required this.date, required this.onDate});
  final String date;
  final ValueChanged<String> onDate;
  @override
  State<TrendsView> createState() => _TrendsViewState();
}

class _TrendsViewState extends State<TrendsView> {
  int days = 7;
  String selected = 'kcal';
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context), t = m.t;
    final dates = List.generate(
      days,
      (i) => offsetDay(widget.date, 1 - days + i),
    );
    final units = {
      for (final n in nutrients) n.key: n.unit,
      'water': 'ml',
      'weight': m.settings['weightUnit'] as String,
      'periods': t('Einträge', 'entries'),
      'symptoms': t('Einträge', 'entries'),
    };
    final labels = {
      for (final n in nutrients) n.key: t(n.de, n.en),
      'water': t('Wasser', 'Water'),
      'weight': t('Gewicht', 'Weight'),
      'periods': t('Blutungseinträge', 'Bleeding records'),
      'symptoms': t('Symptome', 'Symptoms'),
    };
    final meals = <String, List<Document>>{},
        drinks = <String, List<Document>>{},
        weights = <String, num>{},
        symptoms = <String, int>{};
    for (final set in [('meals', meals), ('drinks', drinks)]) {
      for (final row in m.rows(set.$1)) {
        final String d = row['date'];
        if (d.compareTo(dates.first) >= 0 && d.compareTo(widget.date) <= 0) {
          (set.$2[d] ??= []).add(row);
        }
      }
    }
    for (final w in m.rows('weights')) {
      weights[w['date']] = w['kg'];
    }
    for (final s in m.rows('symptoms')) {
      symptoms.update(s['date'], (v) => v + 1, ifAbsent: () => 1);
    }
    final today = dateKey(DateTime.now());
    final periods = m
        .rows('periods')
        .where(
          (p) =>
              (p['date'] as String).compareTo(widget.date) <= 0 &&
              ((p['end'] ?? today) as String).compareTo(dates.first) >= 0,
        )
        .toList();
    final values = dates.map<_DayValue>((date) {
      if (selected == 'weight') {
        final kg = weights[date];
        if (kg == null) return const _DayValue();
        final value = units[selected] == 'lb' ? kg / 0.45359237 : kg;
        return _DayValue(value.isFinite ? value : null);
      }
      if (selected == 'symptoms') return _DayValue(symptoms[date]);
      if (selected == 'periods') {
        final count = periods
            .where(
              (p) =>
                  (p['date'] as String).compareTo(date) <= 0 &&
                  ((p['end'] ?? today) as String).compareTo(date) >= 0,
            )
            .length;
        return _DayValue(count == 0 ? null : count);
      }
      final foodRows = meals[date] ?? [], drinkRows = drinks[date] ?? [];
      if (selected == 'water' && !drinkRows.any((r) => r['kind'] == 'water')) {
        return const _DayValue();
      }
      if (foodRows.isEmpty && !['water', 'caffeine'].contains(selected)) {
        return const _DayValue();
      }
      if (foodRows.isEmpty &&
          selected == 'caffeine' &&
          !drinkRows.any((r) => r['kind'] == 'caffeine')) {
        return const _DayValue();
      }
      final day = nutritionDay({'meals': foodRows, 'drinks': drinkRows}, date);
      final missing = selected == 'water'
          ? 0
          : foodRows.length - (day['knownCounts'][selected] as int);
      return _DayValue(day['totals'][selected], missing);
    }).toList();
    final known = values.where((v) => v.value != null);
    _DayValue? peak;
    for (final day in known) {
      if (peak == null ||
          day.value! > peak.value! ||
          (day.value == peak.value && !day.partial)) {
        peak = day;
      }
    }
    final hasPartial = values.any((v) => v.partial);
    final unit = units[selected]!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
      children: [
        Text(
          t('Verlauf', 'Trends'),
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 18),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 7, label: Text(t('7 Tage', '7 days'))),
            ButtonSegment(value: 28, label: Text(t('28 Tage', '28 days'))),
          ],
          selected: {days},
          onSelectionChanged: (v) => setState(() => days = v.first),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            IconButton(
              tooltip: t('Früher', 'Earlier'),
              icon: const Icon(Icons.chevron_left),
              onPressed: () => widget.onDate(offsetDay(widget.date, -days)),
            ),
            Expanded(
              child: TextButton(
                onPressed: () async {
                  final d = await pickDay(context, widget.date);
                  if (d != null) widget.onDate(d);
                },
                child: Text(
                  '${displayDate(context, dates.first)} – ${displayDate(context, widget.date)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            IconButton(
              tooltip: t('Später', 'Later'),
              icon: const Icon(Icons.chevron_right),
              onPressed: () => widget.onDate(offsetDay(widget.date, days)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: selected,
          itemHeight: null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('Wert auswählen', 'Select measure'),
          ),
          items: [
            for (final e in labels.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => selected = v);
          },
        ),
        const SizedBox(height: 15),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  labels[selected]!,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text(
                  peak == null
                      ? t('Keine Werte im Zeitraum', 'No values in this range')
                      : '${t('Höchster erfasster Wert', 'Highest recorded value')} · ${peak.label(m, unit)}',
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 14),
                ExcludeSemantics(
                  child: SizedBox(
                    height: 100,
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _Bars(values, peak?.value ?? 0),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (final d in [dates.first, dates.last])
                      Expanded(
                        child: Text(
                          DateFormat.Md(
                            m.en ? 'en' : 'de',
                          ).format(DateTime.parse(d)),
                          textAlign: d == dates.first
                              ? TextAlign.start
                              : TextAlign.end,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
                if (hasPartial)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      t(
                        'Umrandete Balken zeigen Teilsummen. Für einzelne Lebensmittel fehlen Angaben.',
                        'Outlined bars show partial totals. Some foods have no value for this nutrient.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          t('Tageswerte', 'Daily values'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        for (var i = dates.length - 1; i >= 0; i--)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(displayDate(context, dates[i])),
            subtitle: Text(values[i].label(m, unit)),
            trailing: const Icon(Icons.chevron_right, size: 18),
            onTap: () => openPage(context, DayPage(date: dates[i])),
          ),
      ],
    );
  }
}

class _Bars extends CustomPainter {
  _Bars(this.values, this.maximum);
  final List<_DayValue> values;
  final num maximum;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = edge
      ..strokeWidth = 1;
    for (int i = 0; i <= 2; i++) {
      final y = 1 + (s.height - 3) * i / 2;
      c.drawLine(Offset(0, y), Offset(s.width, y), p);
    }
    final slot = s.width / values.length;
    for (var i = 0; i < values.length; i++) {
      final day = values[i];
      final v = day.value;
      if (v == null) continue;
      final height = maximum > 0 ? v / maximum * (s.height - 4) : 0.0;
      p.color = const Color(0xff638665);
      p.style = day.partial ? PaintingStyle.stroke : PaintingStyle.fill;
      p.strokeWidth = 1.5;
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            i * slot + slot * .15,
            s.height - 2 - math.max(height, 2),
            slot * .7,
            math.max(height, 2),
          ),
          const Radius.circular(4),
        ),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars old) => true;
}
