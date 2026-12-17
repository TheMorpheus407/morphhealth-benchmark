import 'dart:math' as math;
import 'cycle_ui.dart';

import 'cycle.dart';
import 'food_ui.dart';
import 'history.dart';
import 'observations.dart';
import 'ui.dart';

class Trends extends StatefulWidget {
  final String initial;
  const Trends({super.key, this.initial = 'nutrition'});
  @override
  State<Trends> createState() => _TrendsState();
}

typedef _Point = ({DateTime day, num? value, String? label, bool partial});

class _TrendsState extends State<Trends> {
  late String area = widget.initial;
  String key = 'kcal';
  String? symptom;
  int days = 7;
  _Point _point(Journal j, DateTime day, String? name) {
    final date = iso(day);
    final entries = j.on(date);
    String? label;
    num? value;
    bool partial = false;
    switch (area) {
      case 'nutrition':
        final d = nutritionDay(entries, date);
        if (key == 'water_ml') {
          if (entries.any((e) => e['kind'] == 'water')) value = d['water_ml'];
        } else {
          value = d['totals'][key];
          partial =
              (d['missing'][key] ?? 0) > 0 || d['estimated'].contains(key);
        }
      case 'cycle':
        final period = entries.where((e) => e['kind'] == 'period').firstOrNull;
        if (period != null) {
          final flow = periodFlow(period, date);
          label = flowName(flow, j.en);
          value = flows.indexOf(flow) + 1;
        }
      case 'weight':
        value = entries.where((e) => e['kind'] == 'weight').firstOrNull?['kg'];
        if (value != null && j.settings['unit'] == 'lb') {
          value = value / .45359237;
        }
      case 'symptoms':
        for (final e in entries) {
          if (e['kind'] == 'symptom' &&
              e['name'].toString().toLowerCase() == name?.toLowerCase()) {
            value = math.max<num>(value ?? 0, e['intensity']);
          }
        }
    }
    return (day: day, value: value, label: label, partial: partial);
  }

  Future<void> _select(
    BuildContext context,
    List<String> items,
    String label,
    String selected,
    String Function(String) name,
  ) async {
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: FractionallySizedBox(
          heightFactor: MediaQuery.viewInsetsOf(context).bottom > 0 ? 1 : .72,
          child: _Chooser(items, label, selected, name),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        if (area == 'nutrition') {
          key = result;
        } else {
          symptom = result;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final color = areaColors[area]!;
    final symptoms = <String, String>{};
    if (area == 'symptoms') {
      for (final e in j.entries) {
        if (e['kind'] == 'symptom') {
          symptoms[(e['name'] as String).toLowerCase()] = e['name'];
        }
      }
    }
    final names = symptoms.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final selected = names.contains(symptom) ? symptom : names.firstOrNull;
    final unit = switch (area) {
      'nutrition' => nutrientUnit(key),
      'weight' => j.settings['unit'],
      'symptoms' => '/ 10',
      _ => '',
    };
    final points = [
      for (var i = 1 - days; i <= 0; i++)
        if (validDate(iso(addDays(j.day, i))))
          _point(j, addDays(j.day, i), selected),
    ];
    final known = points
        .where((p) => p.value != null)
        .map((p) => p.value!)
        .toList();
    String f(num n) => displayNum(n, j.en);
    final title = switch (area) {
      'nutrition' => nutrientName(key, j.en),
      'cycle' => t('Blutungsstärke', 'Flow'),
      'weight' => t('Letzte Messung pro Tag', 'Last reading each day'),
      _ => selected ?? t('Keine Symptome erfasst', 'No symptoms recorded'),
    };
    final hasPicker =
        area == 'nutrition' || (area == 'symptoms' && selected != null);
    final hint = switch (area) {
      'symptoms' => t('Höchste Intensität pro Tag', 'Highest daily intensity'),
      'weight' => t('Letzte Messung pro Tag', 'Last reading each day'),
      'cycle' => t('Von Spotting bis stark', 'From spotting to heavy'),
      _ => t('Tagessummen', 'Daily totals'),
    };
    final average = known.isEmpty
        ? null
        : known.reduce((a, b) => a + b) / known.length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 50),
      children: [
        const DateStrip(),
        const SizedBox(height: 10),
        SegmentedButton<int>(
          segments: [
            for (final n in [7, 28])
              ButtonSegment(value: n, label: Text(t('$n Tage', '$n days'))),
          ],
          selected: {days},
          onSelectionChanged: (v) => setState(() => days = v.first),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          children: [
            for (final a in areas)
              ChoiceChip(
                label: Text(areaName(a, j.en)),
                selected: area == a,
                onSelected: (_) => setState(() => area = a),
                showCheckmark: false,
                selectedColor: areaColors[a]!.withValues(alpha: .14),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  AreaIcon(area),
                  const SizedBox(width: 8),
                  Expanded(
                    child: hasPicker
                        ? TextButton(
                            onPressed: () => area == 'nutrition'
                                ? _select(
                                    context,
                                    ['water_ml', ...nutrientKeys],
                                    t('Nährstoff', 'Nutrient'),
                                    key,
                                    (s) => nutrientName(s, j.en),
                                  )
                                : _select(
                                    context,
                                    names,
                                    t('Symptom', 'Symptom'),
                                    selected!,
                                    (s) => s,
                                  ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const Icon(Icons.expand_more),
                              ],
                            ),
                          )
                        : Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (known.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Text(
                    t(
                      'Keine Werte im gewählten Zeitraum.',
                      'No values in this range.',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted),
                  ),
                )
              else ...[
                Text(
                  area == 'cycle'
                      ? t(
                          known.length == 1
                              ? '1 Tag erfasst'
                              : '${known.length} Tage erfasst',
                          known.length == 1
                              ? '1 day logged'
                              : '${known.length} days logged',
                        )
                      : 'Ø ${f(average!)} $unit',
                  style: const TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 24,
                  ),
                ),
                Text(
                  area == 'weight'
                      ? t('Mittel der erfassten Tage', 'Average of logged days')
                      : hint,
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 14),
                _Chart(points, color, area, f),
                const SizedBox(height: 10),
                Text(
                  [
                    t('– Ohne Wert', '– No value'),
                    if (points.any((p) => p.partial && p.value != null))
                      t(
                        '* Teilsumme oder Schätzung',
                        '* Partial total or estimate',
                      ),
                  ].join('   '),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => pushPage(context, History(area: area)),
                icon: const Icon(Icons.manage_search),
                label: Text(t('Historie', 'History')),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                onPressed: () => switch (area) {
                  'nutrition' => addMeal(context),
                  'weight' => addWeight(context),
                  'symptoms' => addSymptom(context),
                  _ => editPeriod(
                    context,
                    entry: j
                        .on(j.date)
                        .where((e) => e['kind'] == 'period')
                        .firstOrNull,
                  ),
                },
                icon: const Icon(Icons.add),
                label: Text(t('Eintrag', 'Log')),
              ),
            ),
          ],
        ),
        SectionTitle(t('Tageswerte', 'Daily values')),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final point in points.reversed)
                ListTile(
                  title: Text(displayDate(point.day, j.en, year: false)),
                  subtitle: Text(
                    point.label ??
                        (point.value == null
                            ? '–'
                            : '${f(point.value!)} $unit${point.partial ? " *" : ""}'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    j.select(point.day);
                    pushPage(context, const DayDetail());
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Chart extends StatelessWidget {
  final List<_Point> points;
  final Color color;
  final String area;
  final String Function(num n) format;
  const _Chart(this.points, this.color, this.area, this.format);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final values = points.map((p) => p.value).whereType<num>();
    final top = switch (area) {
      'cycle' => 4,
      'symptoms' => 10,
      _ => math.max(.001, values.reduce(math.max)),
    };
    final low = area == 'weight' ? math.max(0, values.reduce(math.min) - 1) : 0;
    final scale = top - low;
    String label(num v) =>
        area == 'cycle' ? flowName('heavy', j.en) : format(v);
    return ExcludeSemantics(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 124,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final s in [label(top), format(low)])
                      Text(
                        s,
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 124,
                  decoration: const BoxDecoration(
                    border: Border.symmetric(
                      horizontal: BorderSide(color: line),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final point in points)
                        Expanded(
                          child: FractionallySizedBox(
                            widthFactor: .68,
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 26),
                                height: point.value == null
                                    ? 2
                                    : 5 +
                                          115 *
                                              ((point.value! - low) / scale)
                                                  .clamp(0, 1),
                                decoration: BoxDecoration(
                                  color: point.value == null ? line : color,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in [points.first.day, points.last.day])
                Flexible(
                  child: Text(
                    displayDate(d, j.en, year: false),
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chooser extends StatefulWidget {
  final List<String> options;
  final String label, selected;
  final String Function(String) name;
  const _Chooser(this.options, this.label, this.selected, this.name);
  @override
  State<_Chooser> createState() => _ChooserState();
}

class _ChooserState extends State<_Chooser> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final options = widget.options
        .where((s) => widget.name(s).toLowerCase().contains(query))
        .toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          TextField(
            onChanged: (value) =>
                setState(() => query = value.toLowerCase().trim()),
            decoration: InputDecoration(
              labelText: widget.label,
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: options.length,
              itemBuilder: (context, i) => ListTile(
                title: Text(widget.name(options[i])),
                selected: options[i] == widget.selected,
                onTap: () => Navigator.pop(context, options[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DayDetail extends StatelessWidget {
  const DayDetail({super.key});
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final entries = j.on(j.date);
    final d = nutritionDay(entries, j.date);
    final totals = d['totals'] as Json;
    return Scaffold(
      appBar: AppBar(title: Text(t('Tagesdetail', 'Day details'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
        children: [
          const DateStrip(),
          for (final a in areas) ...[
            SectionTitle(
              areaName(a, j.en),
              trailing: IconButton(
                tooltip: '${areaName(a, j.en)} · ${t("Eintragen", "Log")}',
                icon: Icon(Icons.add_circle_outline, color: areaColors[a]),
                onPressed: () => switch (a) {
                  'nutrition' => addMeal(context),
                  'weight' => addWeight(context),
                  'symptoms' => addSymptom(context),
                  _ => editPeriod(
                    context,
                    entry: j
                        .on(j.date)
                        .where((e) => e['kind'] == 'period')
                        .firstOrNull,
                  ),
                },
              ),
            ),
            if (a == 'nutrition') ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        for (final k in ['kcal', 'protein', 'carbs', 'fat'])
                          '${nutrientName(k, j.en)}  ${totals[k] == null ? "–" : "${displayNum(totals[k], j.en)} ${nutrientUnit(k)}"}',
                        '${t("Wasser", "Water")}  ${displayNum(d["water_ml"], j.en)} ml',
                        '${t("Koffein", "Caffeine")}  ${totals["caffeine"] == null ? "–" : "${displayNum(d["caffeine_mg"], j.en)} mg"}',
                      ].join('   ·   '),
                      style: const TextStyle(fontSize: 15, height: 1.55),
                    ),
                    if ((d['missing'] as Json).isNotEmpty ||
                        (d['estimated'] as List).isNotEmpty)
                      Text(
                        t(
                          'Nur bekannte Werte, ggf. geschätzt.',
                          'Known values only, may include estimates.',
                        ),
                        style: const TextStyle(color: muted),
                      ),
                    Wrap(
                      children: [
                        for (final water in [true, false])
                          TextButton.icon(
                            onPressed: () => addDrink(context, water: water),
                            icon: const Icon(Icons.add, size: 17),
                            label: Text(
                              water
                                  ? t('Wasser', 'Water')
                                  : t('Koffein', 'Caffeine'),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (!entries.any((e) => areaOf(e) == a))
              Text(
                t('Keine Einträge', 'No entries'),
                style: const TextStyle(color: muted),
              )
            else
              Panel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final e in entries)
                      if (areaOf(e) == a) EntryTile(e),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
