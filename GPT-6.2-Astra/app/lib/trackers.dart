import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'core/cycle.dart';
import 'shared.dart';

typedef _Record = Map<String, dynamic>;

const _rose = Color(0xff8b4555);
const _blush = Color(0xfff7e3e5);
const _sage = Color(0xff386153);
const _dayLimit = 3652058;
const _kgPerLb = 0.45359237;

String _t(BuildContext c, String de, String en) => AppModel.of(c).t(de, en);

String _dayOffset(String key, int offset) {
  final serial = cycleDate(key).difference(DateTime.utc(1)).inDays;
  final safe = (serial + offset).clamp(0, _dayLimit);
  return cycleDayKey(DateTime.utc(1).add(Duration(days: safe)));
}

String _flow(BuildContext c, dynamic value) => switch (value) {
  'light' => _t(c, 'Leicht', 'Light'),
  'heavy' => _t(c, 'Stark', 'Heavy'),
  'spotting' => _t(c, 'Spotting', 'Spotting'),
  _ => _t(c, 'Mittel', 'Medium'),
};

String _localNumber(BuildContext context, num value, {int places = 2}) {
  final fixed = value.toStringAsFixed(places);
  final printed = fixed.contains('e')
      ? fixed
      : fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return AppModel.of(context).en ? printed : printed.replaceAll('.', ',');
}

bool _covers(_Record r, String date, String today) {
  final start = r['date'] as String;
  final observedEnd = r['end'] as String? ?? today;
  return start == date ||
      (start.compareTo(date) <= 0 && observedEnd.compareTo(date) >= 0);
}

String _periodSpan(BuildContext c, _Record row) {
  final start = displayDate(c, row['date']);
  if (row['end'] == row['date']) return start;
  final end = row['end'] == null
      ? _t(c, 'andauernd', 'ongoing')
      : displayDate(c, row['end']);
  return '$start – $end';
}

List<_Record> _recent(Iterable<_Record> items) => items.toList()
  ..sort((a, b) {
    final diff = (b['date'] as String).compareTo(a['date'] as String);
    return diff != 0
        ? diff
        : (b['time'] as String? ?? '').compareTo(a['time'] as String? ?? '');
  });

Future<void> editTracker(
  BuildContext context,
  String collection,
  Map<String, dynamic> row,
) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => _TrackerEditor(
      collection: collection,
      date: row['date'],
      existing: row,
    ),
  ),
);

Future<void> addTracker(BuildContext context, String collection, String date) {
  if (collection == 'weights' || collection == 'periods') {
    final today = dateKey(DateTime.now());
    for (final r in AppModel.of(context).rows(collection)) {
      if (r['date'] == date ||
          (collection == 'periods' && _covers(r, date, today))) {
        return editTracker(context, collection, r);
      }
    }
  }
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => _TrackerEditor(collection: collection, date: date),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, {this.detail});
  final String title;
  final Widget? detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?detail,
      ],
    ),
  );
}

class CyclePage extends StatefulWidget {
  const CyclePage({super.key, required this.date});
  final String date;
  @override
  State<CyclePage> createState() => _CyclePageState();
}

class _CyclePageState extends State<CyclePage> {
  late String selected = widget.date;

  void moveMonth(int delta) {
    final old = cycleDate(selected);
    final start = DateTime.utc(old.year, old.month + delta);
    if (start.year < 1 || start.year > 9999) return;
    final end = DateTime.utc(start.year, start.month + 1, 0);
    setState(
      () => selected = cycleDayKey(
        DateTime.utc(start.year, start.month, math.min(old.day, end.day)),
      ),
    );
  }

  Future<void> jump() async {
    final chosen = await pickDay(context, selected);
    if (chosen != null && mounted) setState(() => selected = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    final periods = m.rows('periods');
    final symptoms = m.rows('symptoms');
    final today = dateKey(DateTime.now());
    final dayPeriods = periods
        .where((r) => _covers(r, selected, today))
        .toList();
    final daySymptoms = _recent(symptoms.where((r) => r['date'] == selected));
    final history = _recent(periods);
    final month = cycleDate(selected);
    final first = DateTime.utc(month.year, month.month);
    final lastDay = DateTime.utc(month.year, month.month + 1, 0).day;
    final monthStart = cycleDayKey(first);
    final monthEnd = cycleDayKey(
      DateTime.utc(month.year, month.month, lastDay),
    );
    final relevant = periods
        .where(
          (r) =>
              (r['date'] as String).compareTo(monthEnd) <= 0 &&
              (r['end'] == null ||
                  (r['end'] as String).compareTo(monthStart) >= 0),
        )
        .toList();
    final symptomDays = symptoms.map((s) => s['date']).toSet();
    final loc = MaterialLocalizations.of(context);
    final forecast = cycleForecast(m.doc, selected);
    final leading = first.weekday - 1;
    final rowCount = ((leading + lastDay) / 7).ceil();
    return Scaffold(
      appBar: AppBar(title: Text(m.t('Zykluskalender', 'Cycle calendar'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 6, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: m.t('Voriger Monat', 'Previous month'),
                        onPressed: () => moveMonth(-1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: TextButton(
                          onPressed: jump,
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              Text(
                                loc.formatMonthYear(month),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const Icon(Icons.expand_more, size: 18),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: m.t('Nächster Monat', 'Next month'),
                        onPressed: () => moveMonth(1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      for (final day
                          in (m.en
                              ? ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
                              : ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So']))
                        Expanded(
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                day,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (var week = 0; week < rowCount; week++)
                    Row(
                      children: List.generate(7, (i) {
                        final day = week * 7 + i - leading + 1;
                        if (day < 1 || day > lastDay) {
                          return const Expanded(child: SizedBox.shrink());
                        }
                        final key = cycleDayKey(
                          DateTime.utc(month.year, month.month, day),
                        );
                        final period = relevant
                            .where((r) => _covers(r, key, today))
                            .firstOrNull;
                        final hasSymptom = symptomDays.contains(key);
                        final withinPrediction =
                            forecast['status'] == 'estimated' &&
                            key.compareTo(forecast['range_start']) >= 0 &&
                            key.compareTo(forecast['range_end']) <= 0;
                        final markers = [
                          if (period != null) _flow(context, period['flow']),
                          if (hasSymptom) m.t('Symptome', 'Symptoms'),
                          if (withinPrediction)
                            m.t('Geschätzter Beginn', 'Estimated start'),
                          if (key == today) m.t('Heute', 'Today'),
                        ];
                        return Expanded(
                          child: Semantics(
                            button: true,
                            onTap: () => setState(() => selected = key),
                            selected: selected == key,
                            label: [
                              loc.formatFullDate(cycleDate(key)),
                              ...markers,
                            ].join(', '),
                            child: ExcludeSemantics(
                              child: InkWell(
                                onTap: () => setState(() => selected = key),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  margin: const EdgeInsets.all(2),
                                  constraints: const BoxConstraints(
                                    minHeight: 44,
                                  ),
                                  decoration: BoxDecoration(
                                    color: key == selected
                                        ? _sage
                                        : period != null
                                        ? _blush
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: withinPrediction
                                          ? _rose
                                          : key == today
                                          ? _sage
                                          : Colors.transparent,
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$day',
                                        style: TextStyle(
                                          color: key == selected
                                              ? Colors.white
                                              : period != null
                                              ? _rose
                                              : null,
                                          fontWeight:
                                              key == selected || key == today
                                              ? FontWeight.bold
                                              : null,
                                        ),
                                      ),
                                      SizedBox(
                                        height: 7,
                                        child: hasSymptom
                                            ? Center(
                                                child: Container(
                                                  width: 5,
                                                  height: 5,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: key == selected
                                                        ? Colors.white
                                                        : _sage,
                                                  ),
                                                ),
                                              )
                                            : null,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _Legend(text: m.t('Blutung', 'Bleeding'), style: 0),
                        _Legend(text: m.t('Symptom', 'Symptom'), style: 1),
                        if (forecast['status'] == 'estimated')
                          _Legend(text: m.t('Schätzung', 'Estimate'), style: 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _Heading(displayDate(context, selected)),
          if (dayPeriods.isEmpty && daySymptoms.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                m.t(
                  'Für diesen Tag ist noch nichts eingetragen.',
                  'No entries for this day yet.',
                ),
              ),
            ),
          for (final p in dayPeriods)
            _TrackerTile(collection: 'periods', row: p),
          for (final s in daySymptoms.take(4))
            _TrackerTile(collection: 'symptoms', row: s),
          if (daySymptoms.length > 4)
            TextButton(
              onPressed: () =>
                  _openHistory(context, 'symptoms', date: selected),
              child: Text(
                m.t(
                  'Alle ${daySymptoms.length} Symptome ansehen',
                  'View all ${daySymptoms.length} symptoms',
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (dayPeriods.isEmpty)
                FilledButton.icon(
                  onPressed: () => addTracker(context, 'periods', selected),
                  icon: const Icon(Icons.add),
                  label: Text(m.t('Periode', 'Period')),
                ),
              OutlinedButton.icon(
                onPressed: () => addTracker(context, 'symptoms', selected),
                icon: const Icon(Icons.add),
                label: Text(m.t('Symptom', 'Symptom')),
              ),
            ],
          ),
          _Heading(m.t('Persönliche Einschätzung', 'Personal estimate')),
          _ForecastCard(forecast: forecast),
          _Heading(
            m.t('Periodenverlauf', 'Period history'),
            detail: history.length > 3
                ? TextButton(
                    onPressed: () => _openHistory(context, 'periods'),
                    child: Text(m.t('Alle', 'View all')),
                  )
                : null,
          ),
          if (history.isEmpty)
            Text(
              m.t(
                'Hier erscheinen deine aufgezeichneten Perioden.',
                'Your recorded periods appear here.',
              ),
            ),
          for (final r in history.take(3))
            _TrackerTile(collection: 'periods', row: r),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.text, required this.style});
  final String text;
  final int style;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: style == 1 ? 6 : 11,
        height: style == 1 ? 6 : 11,
        decoration: BoxDecoration(
          color: style == 0
              ? _blush
              : style == 1
              ? _sage
              : Colors.transparent,
          borderRadius: BorderRadius.circular(style == 1 ? 4 : 3),
          border: style != 1 ? Border.all(color: _rose) : null,
        ),
      ),
      const SizedBox(width: 5),
      Text(text, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

class _ForecastCard extends StatelessWidget {
  const _ForecastCard({required this.forecast});
  final _Record forecast;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    final enabled = forecast['status'] != 'disabled';
    final enough = forecast['expected_start'] != null;
    final expired = forecast['status'] == 'past_window';
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            value: enabled,
            title: Text(m.t('Planung anzeigen', 'Show estimate')),
            onChanged: (v) =>
                updatePreferences(context, {'forecastEnabled': v}),
          ),
          if (enabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (forecast['status'] == 'outside_calendar')
                    Text(
                      m.t(
                        'Das errechnete Zeitfenster liegt außerhalb des darstellbaren Kalenders.',
                        'The estimated window falls outside the supported calendar.',
                      ),
                    )
                  else if (!enough)
                    Text(
                      m.t(
                        'Für die erste Schätzung braucht es zwei erfasste Periodenbeginne. Spotting zählt nicht mit.',
                        'Record two period starts for a first estimate. Spotting is excluded.',
                      ),
                    ),
                  if (enough) ...[
                    Text(
                      expired
                          ? m.t(
                              'Letztes geschätztes Zeitfenster',
                              'Last estimated window',
                            )
                          : m.t(
                              'Geschätzter nächster Beginn',
                              'Estimated next start',
                            ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      displayDate(context, forecast['expected_start']),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    if (forecast['range_start'] != forecast['range_end'])
                      Text(
                        '${m.t('Zeitfenster', 'Window')} · ${displayDate(context, forecast['range_start'])} – ${displayDate(context, forecast['range_end'])}',
                      ),
                    const SizedBox(height: 8),
                    Text(
                      m.t(
                        'Abstände zwischen deinen letzten Periodenbeginnen in Tagen: ${(forecast['intervals_days'] as List).join(', ')}. Der Median beträgt ${forecast['median_days']} Tage.',
                        'Days between your recent period starts: ${(forecast['intervals_days'] as List).join(', ')}. The median is ${forecast['median_days']} days.',
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.t(
                        'Die Schätzung zählt ab dem letzten erfassten Beginn. Kürzester und längster beobachteter Abstand begrenzen das Zeitfenster. Dein nächster Zyklus kann abweichen.',
                        'The estimate counts forward from your last recorded start. The shortest and longest observed intervals define the window. Your next cycle may differ.',
                      ),
                    ),
                    if (expired)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          m.t(
                            'Das Zeitfenster ist vergangen. Ein neuer erfasster Beginn aktualisiert die Schätzung.',
                            'This window has passed. Record a new start to update the estimate.',
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class WeightPage extends StatelessWidget {
  const WeightPage({super.key, required this.date});
  final String date;
  @override
  Widget build(BuildContext context) =>
      _MeasurePage(collection: 'weights', date: date);
}

class SymptomPage extends StatelessWidget {
  const SymptomPage({super.key, required this.date});
  final String date;
  @override
  Widget build(BuildContext context) =>
      _MeasurePage(collection: 'symptoms', date: date);
}

class _MeasurePage extends StatefulWidget {
  const _MeasurePage({required this.collection, required this.date});
  final String collection;
  final String date;
  @override
  State<_MeasurePage> createState() => _MeasurePageState();
}

class _MeasurePageState extends State<_MeasurePage> {
  late String day = widget.date;
  String? selectedSymptom;
  int range = 7;
  bool get weight => widget.collection == 'weights';

  Future<void> jump() async {
    final next = await pickDay(context, day);
    if (next != null && mounted) setState(() => day = next);
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    final all = m.rows(widget.collection);
    final rows = _recent(all.where((r) => r['date'] == day));
    final names = weight
        ? <String>[]
        : (all.map((r) => r['name'] as String).toSet().toList()
            ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase())));
    final name = names.contains(selectedSymptom)
        ? selectedSymptom
        : rows.firstOrNull?['name'] as String? ?? names.firstOrNull;
    final unit = m.settings['weightUnit'] == 'lb' ? 'lb' : 'kg';
    final first = _dayOffset(day, 1 - range);
    final matching = all.where((r) => weight || r['name'] == name);
    final history = _recent(matching);
    final byDate = <String, (double, int)>{};
    for (final r in history) {
      final entryDay = r['date'] as String;
      if (entryDay.compareTo(first) < 0 || entryDay.compareTo(day) > 0) {
        continue;
      }
      final count = byDate[entryDay] ?? (0.0, 0);
      final value = weight
          ? (r['kg'] as num) / (unit == 'lb' ? _kgPerLb : 1)
          : (r['intensity'] as num).toDouble();
      byDate[entryDay] = (count.$1 + value, count.$2 + 1);
    }
    final start = cycleDate(first);
    final points =
        byDate.entries
            .map(
              (e) => Offset(
                cycleDate(e.key).difference(start).inDays.toDouble(),
                e.value.$1 / e.value.$2,
              ),
            )
            .toList()
          ..sort((a, b) => a.dx.compareTo(b.dx));
    return Scaffold(
      appBar: AppBar(
        title: Text(
          weight ? m.t('Gewicht', 'Weight') : m.t('Symptome', 'Symptoms'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              IconButton(
                tooltip: m.t('Voriger Tag', 'Previous day'),
                onPressed: () => setState(() => day = _dayOffset(day, -1)),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: jump,
                  icon: const Icon(Icons.calendar_month_outlined, size: 18),
                  label: Text(
                    displayDate(context, day),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              IconButton(
                tooltip: m.t('Nächster Tag', 'Next day'),
                onPressed: () => setState(() => day = _dayOffset(day, 1)),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          if (weight) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Icon(Icons.monitor_weight_outlined, color: _sage),
                        Text(
                          m.t('Tagesgewicht', 'Daily weight'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      rows.isEmpty
                          ? m.t('Keine Messung', 'No measurement')
                          : '${_localNumber(context, (rows.first['kg'] as num) / (unit == 'lb' ? _kgPerLb : 1))} $unit',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      runSpacing: 8,
                      spacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: () => addTracker(context, 'weights', day),
                          icon: Icon(
                            rows.isEmpty ? Icons.add : Icons.edit_outlined,
                            size: 18,
                          ),
                          label: Text(
                            rows.isEmpty
                                ? m.t('Eintragen', 'Add weight')
                                : m.t('Bearbeiten', 'Edit'),
                          ),
                        ),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 'kg', label: Text('kg')),
                            ButtonSegment(value: 'lb', label: Text('lb')),
                          ],
                          selected: {unit},
                          onSelectionChanged: (s) => updatePreferences(
                            context,
                            {'weightUnit': s.first},
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ] else ...[
            _Heading(m.t('Symptome des Tages', 'Symptoms on this day')),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  m.t(
                    'Für diesen Tag sind keine Symptome eingetragen.',
                    'No symptoms recorded for this day.',
                  ),
                ),
              ),
            for (final row in rows.take(5))
              _TrackerTile(collection: widget.collection, row: row),
            if (rows.length > 5)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _openHistory(context, 'symptoms', date: day),
                  child: Text(
                    m.t(
                      'Alle ${rows.length} Einträge ansehen',
                      'View all ${rows.length} entries',
                    ),
                  ),
                ),
              ),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () => addTracker(context, 'symptoms', day),
                icon: const Icon(Icons.add),
                label: Text(m.t('Symptom eintragen', 'Add symptom')),
              ),
            ),
          ],
          _Heading(m.t('Verlauf', 'Trend')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!weight && names.isNotEmpty) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        final choice = await showSearch<String?>(
                          context: context,
                          delegate: _NameSearch(
                            names,
                            m.t('Symptom auswählen', 'Select a symptom'),
                            m.t('Kein Treffer', 'No results'),
                          ),
                        );
                        if (choice != null && mounted) {
                          setState(() => selectedSymptom = choice);
                        }
                      },
                      icon: const Icon(Icons.tune, size: 18),
                      label: Text(name ?? ''),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SegmentedButton<int>(
                    showSelectedIcon: false,
                    selected: {range},
                    segments: [
                      for (final days in [7, 28])
                        ButtonSegment(
                          value: days,
                          label: Text(m.t('$days Tage', '$days days')),
                        ),
                    ],
                    onSelectionChanged: (s) => setState(() => range = s.first),
                  ),
                  const SizedBox(height: 16),
                  if (points.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        m.t(
                          'In diesem Zeitraum sind keine Werte eingetragen.',
                          'No values recorded during this period.',
                        ),
                      ),
                    )
                  else ...[
                    Text(
                      weight
                          ? m.t('Gewicht in $unit', 'Weight in $unit')
                          : m.t(
                              'Mittlere Intensität je Tag · 0–10',
                              'Average daily intensity · 0–10',
                            ),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    _TrendPlot(
                      points: points,
                      days: range,
                      weight: weight,
                      first: first,
                    ),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          displayDate(context, first),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayDate(context, day),
                          textAlign: TextAlign.end,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          _Heading(
            weight
                ? m.t('Messungen', 'Measurements')
                : m.t('Symptomverlauf', 'Symptom history'),
            detail: history.length > 4
                ? TextButton(
                    onPressed: () =>
                        _openHistory(context, widget.collection, name: name),
                    child: Text(m.t('Alle', 'View all')),
                  )
                : null,
          ),
          if (history.isEmpty)
            Text(
              weight
                  ? m.t(
                      'Hier erscheinen deine Messungen.',
                      'Your measurements appear here.',
                    )
                  : m.t(
                      'Hier erscheinen deine Symptome.',
                      'Your symptom entries appear here.',
                    ),
            ),
          for (final row in history.take(4))
            _TrackerTile(collection: widget.collection, row: row),
        ],
      ),
    );
  }
}

class _NameSearch extends SearchDelegate<String?> {
  _NameSearch(this.names, String label, this.empty)
    : super(searchFieldLabel: label);
  final List<String> names;
  final String empty;
  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
      onPressed: () => query = '',
      icon: const Icon(Icons.clear),
    ),
  ];
  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));
  @override
  Widget buildSuggestions(BuildContext context) => buildResults(context);
  @override
  Widget buildResults(BuildContext context) {
    final result = names
        .where((n) => n.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return result.isEmpty
        ? Center(child: Text(empty))
        : ListView.builder(
            itemCount: result.length,
            itemBuilder: (c, i) => ListTile(
              title: Text(result[i]),
              onTap: () => close(context, result[i]),
            ),
          );
  }
}

class _TrendPlot extends StatelessWidget {
  const _TrendPlot({
    required this.points,
    required this.days,
    required this.weight,
    required this.first,
  });
  final List<Offset> points;
  final int days;
  final bool weight;
  final String first;
  @override
  Widget build(BuildContext context) {
    final values = points.map((e) => e.dy);
    final lower = weight ? values.reduce(math.min) : 0.0;
    final upper = weight ? values.reduce(math.max) : 10.0;
    final low = lower == upper ? math.max(0.0, lower - 0.5) : lower;
    final high = lower == upper ? upper + 0.5 : upper;
    return Semantics(
      label: points
          .map(
            (p) =>
                '${displayDate(context, _dayOffset(first, p.dx.toInt()))}: ${_localNumber(context, p.dy)}',
          )
          .join('. '),
      child: ExcludeSemantics(
        child: SizedBox(
          height: 120,
          child: Row(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _localNumber(context, high),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  Text(
                    _localNumber(context, low),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
              const SizedBox(width: 8),
              Expanded(
                child: CustomPaint(
                  size: const Size(double.infinity, 120),
                  painter: _PlotPainter(points, days, low, high),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlotPainter extends CustomPainter {
  const _PlotPainter(this.points, this.days, this.low, this.high);
  final List<Offset> points;
  final int days;
  final double low, high;
  @override
  void paint(Canvas canvas, Size size) {
    final width = math.max(0.0, size.width - 12);
    final height = math.max(0.0, size.height - 14);
    final grid = Paint()
      ..color = const Color(0xffd2dad5)
      ..strokeWidth = 1;
    for (final y in [7.0, 7 + height / 2, 7 + height]) {
      canvas.drawLine(Offset(5, y), Offset(size.width - 5, y), grid);
    }
    final line = Paint()
      ..color = _sage
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    Offset? previous;
    for (final p in points) {
      final screen = Offset(
        6 + p.dx * width / (days - 1),
        7 + (high - p.dy) * height / (high - low),
      );
      if (previous != null) canvas.drawLine(previous, screen, line);
      canvas.drawCircle(screen, 4, line);
      previous = screen;
    }
  }

  @override
  bool shouldRepaint(_PlotPainter old) =>
      points != old.points ||
      low != old.low ||
      high != old.high ||
      days != old.days;
}

void _openHistory(
  BuildContext c,
  String collection, {
  String? name,
  String? date,
}) {
  Navigator.of(c).push(
    MaterialPageRoute<void>(
      builder: (context) {
        final m = AppModel.of(context);
        final history = _recent(
          m
              .rows(collection)
              .where(
                (r) =>
                    (name == null || r['name'] == name) &&
                    (date == null || r['date'] == date),
              ),
        );
        final title = switch (collection) {
          'periods' => m.t('Periodenverlauf', 'Period history'),
          'weights' => m.t('Gewichtsverlauf', 'Weight history'),
          _ => name ?? m.t('Symptomverlauf', 'Symptom history'),
        };
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: history.length,
            itemBuilder: (_, i) =>
                _TrackerTile(collection: collection, row: history[i]),
          ),
        );
      },
    ),
  );
}

class _TrackerTile extends StatelessWidget {
  const _TrackerTile({required this.collection, required this.row});
  final String collection;
  final _Record row;
  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    late final String title, description;
    late final IconData icon;
    final note = (row['note'] as String? ?? '').trim();
    switch (collection) {
      case 'periods':
        title = _periodSpan(context, row);
        description = [
          _flow(context, row['flow']),
          if (note.isNotEmpty) note,
        ].join(' · ');
        icon = Icons.water_drop_outlined;
      case 'weights':
        final lb = m.settings['weightUnit'] == 'lb';
        title =
            '${_localNumber(context, (row['kg'] as num) / (lb ? _kgPerLb : 1))} ${lb ? 'lb' : 'kg'}';
        description = displayDate(context, row['date']);
        icon = Icons.monitor_weight_outlined;
      default:
        title = '${row['name']} · ${row['intensity']}/10';
        description = [
          displayDate(context, row['date']),
          row['time'],
          if (note.isNotEmpty) note,
        ].join(' · ');
        icon = Icons.bubble_chart_outlined;
    }
    return Card(
      child: ListTile(
        leading: Icon(icon, color: collection == 'periods' ? _rose : _sage),
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          description,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right, size: 20),
        onTap: () => editTracker(context, collection, row),
      ),
    );
  }
}

class _TrackerEditor extends StatefulWidget {
  const _TrackerEditor({
    required this.collection,
    required this.date,
    this.existing,
  });
  final String collection, date;
  final _Record? existing;
  @override
  State<_TrackerEditor> createState() => _TrackerEditorState();
}

class _TrackerEditorState extends State<_TrackerEditor> {
  final form = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final weightController = TextEditingController();
  final noteController = TextEditingController();
  late String start = widget.date;
  late String time = widget.existing?['time'] ?? nowTime();
  late String flow = widget.existing?['flow'] ?? 'medium';
  late int intensity = widget.existing?['intensity'] ?? 5;
  late String end = widget.existing?['end'] ?? widget.date;
  late bool ongoing = widget.existing == null
      ? start == dateKey(DateTime.now())
      : widget.existing?['end'] == null;
  late String unit;
  double? originalKg;
  String initialWeightText = '';
  late final List<String> suggestions;
  bool initialized = false, saving = false;
  String? problem;

  bool get period => widget.collection == 'periods';
  bool get weight => widget.collection == 'weights';
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (initialized) return;
    initialized = true;
    final m = AppModel.of(context);
    suggestions = period || weight
        ? const <String>[]
        : _recent(
            m.rows('symptoms'),
          ).map((r) => r['name'] as String).toSet().take(4).toList();
    unit = m.settings['weightUnit'] == 'lb' ? 'lb' : 'kg';
    originalKg = (widget.existing?['kg'] as num?)?.toDouble();
    if (originalKg != null) {
      initialWeightText = _localNumber(
        context,
        originalKg! / (unit == 'lb' ? _kgPerLb : 1),
        places: 4,
      );
      weightController.text = initialWeightText;
    }
    nameController.text = widget.existing?['name'] ?? '';
    noteController.text = widget.existing?['note'] ?? '';
  }

  @override
  void dispose() {
    nameController.dispose();
    weightController.dispose();
    noteController.dispose();
    super.dispose();
  }

  double? enteredKg() {
    if (originalKg != null && weightController.text == initialWeightText) {
      return originalKg;
    }
    final amount = double.tryParse(
      weightController.text.trim().replaceAll(',', '.'),
    );
    if (amount == null || !amount.isFinite || amount <= 0) return null;
    final kg = amount * (unit == 'lb' ? _kgPerLb : 1);
    return kg > 0 && kg.isFinite ? kg : null;
  }

  void changeUnit(String next) {
    final kg = enteredKg();
    setState(() {
      unit = next;
      if (kg != null) {
        originalKg = kg;
        initialWeightText = _localNumber(
          context,
          kg / (next == 'lb' ? _kgPerLb : 1),
          places: 4,
        );
        weightController.text = initialWeightText;
      }
    });
  }

  Future<void> dateField(bool isEnd) async {
    final d = await pickDay(context, isEnd ? end : start);
    if (!mounted || d == null) return;
    setState(() {
      if (isEnd) {
        end = d;
      } else {
        if (end == start || end.compareTo(d) < 0) end = d;
        start = d;
      }
      problem = null;
    });
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    final m = AppModel.of(context);
    final id = widget.existing?['id'] ?? newId();
    final record = <String, dynamic>{'id': id, 'date': start};
    String? error;
    if (period) {
      final others = m.rows('periods').where((r) => r['id'] != id);
      if (!ongoing && end.compareTo(start) < 0) {
        error = m.t(
          'Das Ende liegt vor dem Beginn.',
          'The end precedes the start.',
        );
      } else if (others.any(
        (r) =>
            (ongoing || (r['date'] as String).compareTo(end) <= 0) &&
            (r['end'] == null || (r['end'] as String).compareTo(start) >= 0),
      )) {
        error = m.t(
          'Diese Tage gehören bereits zu einer aufgezeichneten Blutung. Prüfe die Daten und das Ende offener Einträge.',
          'These dates overlap a recorded bleed. Check the dates and the end of ongoing entries.',
        );
      }
      record.addAll({
        'end': ongoing ? null : end,
        'flow': flow,
        'note': noteController.text.trim(),
      });
    } else if (weight) {
      if (m.rows('weights').any((r) => r['id'] != id && r['date'] == start)) {
        error = m.t(
          'Für dieses Datum gibt es bereits eine Messung. Du kannst sie in der Tagesansicht bearbeiten.',
          'This date already has a measurement. Edit it in the day view.',
        );
      }
      record['kg'] = enteredKg();
    } else {
      record.addAll({
        'name': nameController.text.trim(),
        'intensity': intensity,
        'time': time,
        'note': noteController.text.trim(),
      });
    }
    if (error != null) {
      setState(() => problem = error);
      return;
    }
    setState(() {
      saving = true;
      problem = null;
    });
    try {
      await m.put(widget.collection, record);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          problem = m.t(
            'Speichern fehlgeschlagen. Dein Eintrag bleibt zum Bearbeiten geöffnet.',
            'Could not save. Your entry is still open for editing.',
          );
        });
      }
    }
  }

  Future<void> delete() async {
    final m = AppModel.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(m.t('Eintrag löschen?', 'Delete entry?')),
        content: Text(
          m.t(
            'Der Eintrag wird aus deinem Tagebuch entfernt.',
            'This entry will be removed from your journal.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(m.t('Abbrechen', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(m.t('Löschen', 'Delete')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => saving = true);
    try {
      await m.remove(widget.collection, widget.existing!['id']);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          problem = m.t(
            'Der Eintrag konnte nicht gelöscht werden.',
            'Could not delete the entry.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    final title = period
        ? m.t('Periode', 'Period')
        : weight
        ? m.t('Gewicht', 'Weight')
        : m.t('Symptom', 'Symptom');
    final dateCaption = period ? m.t('Beginn', 'Start') : m.t('Datum', 'Date');
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? m.t('$title eintragen', 'Add ${title.toLowerCase()}')
              : m.t('$title bearbeiten', 'Edit ${title.toLowerCase()}'),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
            children: [
              if (!period && !weight) ...[
                TextFormField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: m.t('Symptomname', 'Symptom name'),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? m.t('Bitte gib einen Namen ein.', 'Enter a name.')
                      : null,
                ),
                if (suggestions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (final s in suggestions)
                          ActionChip(
                            label: Text(s, overflow: TextOverflow.ellipsis),
                            onPressed: () => nameController.text = s,
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 10),
              ],
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(dateCaption),
                      subtitle: Text(
                        MaterialLocalizations.of(
                          context,
                        ).formatFullDate(cycleDate(start)),
                      ),
                      trailing: const Icon(Icons.expand_more),
                      onTap: () => dateField(false),
                    ),
                    if (period) ...[
                      const Divider(),
                      SwitchListTile(
                        value: ongoing,
                        title: Text(
                          m.t('Blutung dauert an', 'Bleeding is ongoing'),
                        ),
                        onChanged: (v) => setState(() {
                          ongoing = v;
                          problem = null;
                        }),
                      ),
                      if (!ongoing)
                        ListTile(
                          leading: const Icon(Icons.event_outlined),
                          title: Text(
                            m.t('Ende (einschließlich)', 'End (inclusive)'),
                          ),
                          subtitle: Text(
                            MaterialLocalizations.of(
                              context,
                            ).formatFullDate(cycleDate(end)),
                          ),
                          trailing: const Icon(Icons.expand_more),
                          onTap: () => dateField(true),
                        ),
                    ],
                    if (!period && !weight) ...[
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.access_time),
                        title: Text(m.t('Uhrzeit', 'Time')),
                        subtitle: Text(time),
                        trailing: const Icon(Icons.expand_more),
                        onTap: () async {
                          final chosen = await pickClock(context, time);
                          if (mounted && chosen != null) {
                            setState(() => time = chosen);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
              if (weight) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<String>(
                    selected: {unit},
                    onSelectionChanged: (s) => changeUnit(s.first),
                    segments: const [
                      ButtonSegment(value: 'kg', label: Text('kg')),
                      ButtonSegment(value: 'lb', label: Text('lb')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: weightController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: m.t('Gewicht', 'Weight'),
                    suffixText: unit,
                  ),
                  validator: (_) => enteredKg() == null
                      ? m.t(
                          'Gib ein positives Gewicht ein.',
                          'Enter a positive weight.',
                        )
                      : null,
                ),
              ] else ...[
                if (period) ...[
                  _Heading(m.t('Blutungsstärke', 'Flow')),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final f in ['spotting', 'light', 'medium', 'heavy'])
                        ChoiceChip(
                          label: Text(_flow(context, f)),
                          selected: f == flow,
                          onSelected: (_) => setState(() => flow = f),
                        ),
                    ],
                  ),
                ] else ...[
                  _Heading(
                    m.t('Intensität', 'Intensity'),
                    detail: Text(
                      '$intensity / 10',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Slider(
                    value: intensity.toDouble(),
                    max: 10,
                    divisions: 10,
                    label: '$intensity',
                    semanticFormatterCallback: (v) => '${v.round()} / 10',
                    onChanged: (n) => setState(() => intensity = n.round()),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text(m.t('0 · Keine', '0 · None'))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          m.t('10 · Sehr stark', '10 · Very strong'),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: noteController,
                  minLines: 2,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: m.t('Notiz (optional)', 'Note (optional)'),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              if (problem != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      problem!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.check),
                label: Text(m.t('Speichern', 'Save')),
              ),
              if (widget.existing != null)
                TextButton.icon(
                  onPressed: saving ? null : delete,
                  icon: const Icon(Icons.delete_outline),
                  label: Text(m.t('Eintrag löschen', 'Delete entry')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
