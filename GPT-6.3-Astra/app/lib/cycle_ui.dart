import 'dart:math' as math;

import 'package:intl/intl.dart';

import 'cycle.dart';
import 'ui.dart';

const _caption = TextStyle(color: muted, fontSize: 13);
const _bold = TextStyle(color: ink, fontWeight: FontWeight.w700, fontSize: 16);
const _blush = Color(0xFFFFF1F3);
const _aqua = Color(0xFFE0F4EF);

String _date(String day, bool en, {bool year = true}) =>
    displayDate(dateOf(day), en, year: year);

String _range(String start, String? end, bool en) {
  if (end == null) return '${_date(start, en)} · ${en ? "Ongoing" : "Laufend"}';
  if (start == end) return _date(start, en);
  final sameYear = start.substring(0, 4) == end.substring(0, 4);
  return '${_date(start, en, year: !sameYear)} – ${_date(end, en)}';
}

String _days(int days, bool en) => en
    ? '$days ${days == 1 ? "day" : "days"}'
    : '$days ${days == 1 ? "Tag" : "Tage"}';

class CycleTab extends StatelessWidget {
  const CycleTab({super.key});

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final today = iso(DateTime.now());
    final periods = [...j.periods]
      ..sort((a, b) => (b['date'] as String).compareTo(a['date']));
    final current = periods.where((p) => isOn(p, j.date)).firstOrNull;
    final symptoms = j.on(j.date).where((e) => e['kind'] == 'symptom').toList();
    final prediction = j.settings['forecast'] ? forecast(periods, today) : null;
    final top = [
      _Plan(prediction),
      const SizedBox(height: 12),
      _Calendar(periods, prediction, today),
      SectionTitle(displayDate(j.day, j.en)),
      if (current != null) ...[
        _SelectedPeriod(current),
        const SizedBox(height: 10),
      ],
      _Actions(current, today),
    ];
    // Both symptom and period lists stay lazy with multi-year journals.
    return ListView.builder(
      key: const PageStorageKey('cycle'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      itemCount: top.length + symptoms.length + 1 + math.max(1, periods.length),
      itemBuilder: (_, i) {
        if (i < top.length) return top[i];
        i -= top.length;
        if (i < symptoms.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: EntryTile(symptoms[i]),
          );
        }
        i -= symptoms.length;
        if (i == 0) {
          return SectionTitle(j.t('Periodenverlauf', 'Period history'));
        }
        if (periods.isEmpty) {
          return Text(
            j.t('Noch keine Periode eingetragen.', 'No periods recorded yet.'),
            style: _caption,
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _Episode(periods[i - 1]),
        );
      },
    );
  }
}

class _Plan extends StatelessWidget {
  final Json? prediction;
  const _Plan(this.prediction);

  void _details(BuildContext context, Journal j, Json f) {
    final List intervals = f['intervals'];
    final List skipped = f['excluded_indices'];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                j.t('Deine Schätzung', 'Your estimate'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (intervals.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '${j.t("Letzter Beginn", "Last start")} · ${_date(f["last_start"], j.en)}',
                ),
                if (f['status'] != 'elapsed')
                  Text(
                    '${j.t("Heute", "Today")} · ${j.t("Zyklustag", "Cycle day")} ${f["cycle_day"]}',
                  ),
                Text(
                  '${j.t("Geschätzter Beginn", "Estimated start")} · ${_date(f["expected"], j.en)}',
                ),
                Text(_range(f['earliest'], f['latest'], j.en), style: _bold),
                SectionTitle(j.t('Abstände in Tagen', 'Intervals in days')),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (int i = 0; i < intervals.length; i++)
                      Semantics(
                        label: skipped.contains(i)
                            ? '${intervals[i]} ${j.t("ausgelassen", "excluded")}'
                            : '${intervals[i]}',
                        excludeSemantics: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: skipped.contains(i) ? paper : _blush,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${intervals[i]}',
                            style: _bold.copyWith(
                              color: skipped.contains(i) ? muted : rose,
                              decoration: skipped.contains(i)
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  j.t(
                    'Vom ältesten zum jüngsten Abstand',
                    'Oldest to most recent',
                  ),
                  style: _caption,
                ),
              ],
              const SizedBox(height: 14),
              Text(f['explanation'][j.en ? 'en' : 'de']),
              const SizedBox(height: 14),
              Text(
                j.t(
                  'Nur zur persönlichen Planung. Für Verhütung oder medizinische Entscheidungen ungeeignet.',
                  'For personal planning only. Unsuitable for contraception or medical decisions.',
                ),
                style: _caption,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(j.t('Schließen', 'Close')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final f = prediction;
    final passed = f?['status'] == 'elapsed';
    final enabled = f != null;
    final toggle = j.t('Nächste Periode schätzen', 'Estimate next period');
    final title = !enabled
        ? j.t('Nur Tagebuch', 'Diary only')
        : passed
        ? j.t('Zeitfenster vorbei', 'Window has passed')
        : j.t('Nächste Periode', 'Next period');
    return Panel(
      color: enabled ? _blush : null,
      padding: const EdgeInsets.fromLTRB(16, 6, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_outlined, color: rose, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: _bold)),
              if (enabled)
                IconButton(
                  tooltip: j.t(
                    'Wie entsteht die Schätzung?',
                    'How is the estimate calculated?',
                  ),
                  onPressed: () => _details(context, j, f),
                  icon: const Icon(
                    Icons.info_outline_rounded,
                    color: rose,
                    size: 22,
                  ),
                ),
              Semantics(
                label: toggle,
                child: Switch(
                  activeTrackColor: rose,
                  value: enabled,
                  onChanged: (value) => j.configure({'forecast': value}),
                ),
              ),
            ],
          ),
          if (!enabled)
            Text(
              j.t('Schätzung ausgeschaltet', 'Estimates are off'),
              style: _caption,
            )
          else if (f['status'] == 'insufficient')
            Text(
              f['start_count'] == 0
                  ? j.t(
                      'Ab zwei Periodenanfängen siehst du eine erste Schätzung.',
                      'Record two period starts to see a first estimate.',
                    )
                  : j.t(
                      'Noch ein Periodenanfang bis zur ersten Schätzung.',
                      'One more period start is needed for an estimate.',
                    ),
              style: const TextStyle(color: ink),
            )
          else if (passed)
            Text(
              j.t(
                'Letzte Schätzung bis ${_date(f["latest"], j.en)}. Ein neuer Beginn aktualisiert die Planung.',
                'Last estimate through ${_date(f["latest"], j.en)}. Log a new start to update the estimate.',
              ),
            )
          else ...[
            Text(
              _range(f['earliest'], f['latest'], j.en),
              style: _bold.copyWith(color: rose, fontSize: 21),
            ),
            const SizedBox(height: 2),
            Text(
              [
                j.t(
                  'Beginn um den ${_date(f["expected"], false, year: false)}',
                  'Start around ${_date(f["expected"], true, year: false)}',
                ),
                switch (f['quality']) {
                  'preliminary' => j.t('Wenige Daten', 'Limited data'),
                  'variable' => j.t('Stärker schwankend', 'More variable'),
                  _ => j.t('Schätzung', 'Estimate'),
                },
              ].join(' · '),
            ),
            if (validDate(f['expected']) &&
                !j.date.startsWith((f['expected'] as String).substring(0, 7)))
              TextButton.icon(
                onPressed: () => j.select(dateOf(f['expected'])),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(j.t('Im Kalender zeigen', 'Show in calendar')),
              ),
          ],
        ],
      ),
    );
  }
}

class _Calendar extends StatelessWidget {
  final List<Json> periods;
  final Json? prediction;
  final String today;
  const _Calendar(this.periods, this.prediction, this.today);

  void _move(Journal j, int step) {
    final d = j.day;
    final last = DateTime(d.year, d.month + step + 1, 0);
    j.select(DateTime(last.year, last.month, math.min(last.day, d.day)));
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final d = j.day;
    final first = DateTime(d.year, d.month);
    final last = DateTime(d.year, d.month + 1, 0);
    final start = iso(first);
    final end = iso(last);
    final offset = first.weekday - 1;
    final marks = <String, String>{};
    for (final p in periods) {
      final String from = p['date'], to = p['end'] ?? today;
      if (from.compareTo(end) > 0) continue;
      if (to.compareTo(start) < 0) break;
      final DateTime a = from.compareTo(start) < 0 ? first : dateOf(from);
      final DateTime b = to.compareTo(end) > 0 ? last : dateOf(to);
      for (var day = a; !day.isAfter(b); day = addDays(day, 1)) {
        marks[iso(day)] = periodFlow(p, iso(day));
      }
    }
    final symptoms = <String>{
      for (final e in j.entries)
        if (e['kind'] == 'symptom' &&
            (e['date'] as String).startsWith(start.substring(0, 7)))
          e['date'],
    };
    final f = prediction;
    final projecting =
        f != null && (f['status'] == 'upcoming' || f['status'] == 'window');
    final weekdays = j.en
        ? const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su']
        : const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    final month = DateFormat.yMMMM(j.en ? 'en' : 'de').format(first);
    final slot = math.max(
      48.0,
      MediaQuery.textScalerOf(context).scale(15) * 1.4 + 22,
    );
    return Panel(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () async {
                    final day = await pickDate(context, d);
                    if (day != null && context.mounted) j.select(day);
                  },
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  child: Row(
                    children: [
                      Flexible(child: Text(month, style: _bold)),
                      const Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: ink,
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => j.select(dateOf(today)),
                tooltip: j.t('Heute', 'Today'),
                icon: const Icon(Icons.today_rounded, size: 21),
              ),
              IconButton(
                tooltip: j.t('Vorheriger Monat', 'Previous month'),
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: start == '1900-01-01' ? null : () => _move(j, -1),
              ),
              IconButton(
                tooltip: j.t('Nächster Monat', 'Next month'),
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: end == '2100-12-31' ? null : () => _move(j, 1),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                for (final w in weekdays)
                  Expanded(
                    child: Center(child: Text(w, style: _caption)),
                  ),
              ],
            ),
          ),
          for (int row = 0; row < (last.day + offset + 6) ~/ 7; row++)
            SizedBox(
              height: slot,
              child: Row(
                children: [
                  for (int col = 0; col < 7; col++)
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final n = row * 7 + col + 1 - offset;
                          if (n < 1 || n > last.day) {
                            return const SizedBox.shrink();
                          }
                          final day = DateTime(d.year, d.month, n);
                          final key = iso(day);
                          return _Day(
                            day: day,
                            flow: marks[key],
                            symptom: symptoms.contains(key),
                            today: key == today,
                            predicted:
                                projecting &&
                                key.compareTo(f['earliest']) >= 0 &&
                                key.compareTo(f['latest']) <= 0,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          const Divider(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 14,
            runSpacing: 5,
            children: [
              _Legend(_dots('medium', false, false), j.t('Periode', 'Period')),
              _Legend(_dots('spotting', false, false), 'Spotting'),
              _Legend(_dots(null, true, false), j.t('Symptom', 'Symptom')),
              if (projecting)
                _Legend(_dots(null, false, true), j.t('Schätzung', 'Estimate')),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Widget icon;
  final String label;
  const _Legend(this.icon, this.label);
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(width: 5),
        Flexible(child: Text(label, style: _caption)),
      ],
    );
  }
}

Widget _dots(String? flow, bool symptom, bool predicted) {
  Widget dot(Color color, {bool ring = false, double width = 6}) => Container(
    height: 6,
    width: width,
    margin: const EdgeInsets.symmetric(horizontal: 1),
    decoration: BoxDecoration(
      color: ring ? null : color,
      borderRadius: BorderRadius.circular(4),
      border: ring ? Border.all(color: color, width: 1.5) : null,
    ),
  );
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (flow == 'spotting')
        dot(rose, ring: true)
      else if (flow != null)
        for (int i = 0; i < flows.indexOf(flow); i++) dot(rose)
      else if (predicted)
        dot(teal, width: 14),
      if (symptom) dot(violet),
    ],
  );
}

class _Day extends StatelessWidget {
  final DateTime day;
  final String? flow;
  final bool symptom, today, predicted;
  const _Day({
    required this.day,
    this.flow,
    required this.symptom,
    required this.today,
    required this.predicted,
  });

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final selected = iso(day) == j.date;
    final label = [
      displayDate(day, j.en),
      if (today) j.t('Heute', 'Today'),
      if (flow != null) flowName(flow!, j.en),
      if (symptom) j.t('Symptome', 'Symptoms'),
      if (predicted && flow == null)
        j.t('Geschätzter Beginn', 'Estimated start'),
    ].join(', ');
    void choose() => j.select(day);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: choose,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: choose,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 1),
          decoration: BoxDecoration(
            color: flow != null
                ? _blush
                : predicted
                ? _aqua
                : null,
            borderRadius: BorderRadius.circular(11),
          ),
          padding: const EdgeInsets.only(bottom: 3),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? ink : null,
                    border: today && !selected
                        ? Border.all(color: teal, width: 1.5)
                        : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${day.day}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: selected || today || flow != null
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: selected
                            ? Colors.white
                            : flow != null
                            ? rose
                            : ink,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 7,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _dots(flow, symptom, predicted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final Json? period;
  final String today;
  const _Actions(this.period, this.today);

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final future = j.date.compareTo(today) > 0;
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        if (future)
          TextButton.icon(
            onPressed: () => j.select(dateOf(today)),
            icon: const Icon(Icons.today_rounded),
            label: Text(j.t('Zurück zu heute', 'Back to today')),
          )
        else if (period == null)
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: rose,
              foregroundColor: Colors.white,
            ),
            onPressed: () => editPeriod(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(j.t('Periode', 'Period')),
          ),
        OutlinedButton.icon(
          onPressed: () => addSymptom(context),
          icon: const Icon(Icons.add_rounded, color: violet),
          label: Text(
            j.t('Symptom', 'Symptom'),
            style: const TextStyle(color: violet),
          ),
        ),
      ],
    );
  }
}

class _Episode extends StatelessWidget {
  final Json period;
  const _Episode(this.period);

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final String start = period['date'];
    final int duration =
        calendarDays(start, period['end'] ?? iso(DateTime.now())) + 1;
    final String note = period['note'];
    final Json overrides = period['flows'] ?? <String, dynamic>{};
    final actual = {
      if (overrides.length < duration) period['flow'],
      ...overrides.values,
    };
    return Panel(
      onTap: () => editPeriod(context, entry: period),
      child: Row(
        children: [
          const Icon(Icons.water_drop_outlined, color: rose, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_range(start, period['end'], j.en), style: _bold),
                const SizedBox(height: 4),
                Text(
                  [
                    _days(duration, j.en),
                    flows
                        .where(actual.contains)
                        .map((value) => flowName(value, j.en))
                        .join(', '),
                  ].join(' · '),
                  style: _caption,
                ),
                if (note.isNotEmpty)
                  Text(note, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    );
  }
}

class _SelectedPeriod extends StatelessWidget {
  final Json period;
  const _SelectedPeriod(this.period);

  Future<void> _end(BuildContext context, Journal j) async {
    final String date = j.date;
    final Json overrides = {...?period['flows']};
    final count = overrides.length;
    overrides.removeWhere((k, v) => k.compareTo(date) > 0);
    final message = [
      _range(period['date'], date, j.en),
      if (overrides.length < count)
        j.t(
          'Spätere Tageswerte werden entfernt.',
          'Later daily values will be removed.',
        ),
    ].join('\n');
    if (await confirm(
      context,
      j.t('Periode beenden?', 'End period?'),
      message,
      action: j.t('Beenden', 'End'),
    )) {
      await j.save({...period, 'end': date, 'flows': overrides});
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final date = j.date;
    final current = periodFlow(period, date);
    final String note = period['note'];
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _range(period['date'], period['end'], j.en),
                      style: _bold,
                    ),
                    Text(
                      j.t('Blutungsstärke an diesem Tag', 'Flow on this day'),
                      style: _caption,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: j.t('Periode bearbeiten', 'Edit period'),
                icon: const Icon(Icons.edit_outlined, color: rose),
                onPressed: () => editPeriod(context, entry: period),
              ),
            ],
          ),
          const SizedBox(height: 4),
          _FlowChoice(current, (flow) async {
            final Json overrides = {...?period['flows']};
            if (flow == period['flow']) {
              overrides.remove(date);
            } else {
              overrides[date] = flow;
            }
            await j.save({...period, 'flows': overrides});
          }),
          if (note.isNotEmpty)
            Text(note, maxLines: 3, overflow: TextOverflow.ellipsis),
          if (period['end'] == null && calendarDays(period['date'], date) < 365)
            TextButton(
              onPressed: () => _end(context, j),
              child: Text(j.t('An diesem Tag beenden', 'End on this day')),
            ),
        ],
      ),
    );
  }
}

class _FlowChoice extends StatelessWidget {
  final String current;
  final ValueChanged<String> change;
  const _FlowChoice(this.current, this.change);
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    return Wrap(
      spacing: 6,
      children: [
        for (final flow in flows)
          ChoiceChip(
            selected: current == flow,
            selectedColor: _blush,
            checkmarkColor: rose,
            labelPadding: const EdgeInsets.symmetric(horizontal: 2),
            labelStyle: TextStyle(
              fontWeight: current == flow ? FontWeight.w700 : FontWeight.w500,
              color: current == flow ? rose : ink,
            ),
            label: Text(flowName(flow, j.en)),
            onSelected: (checked) {
              if (checked) change(flow);
            },
          ),
      ],
    );
  }
}

void editPeriod(BuildContext context, {Json? entry}) {
  final j = Journal.of(context);
  final today = DateUtils.dateOnly(DateTime.now());
  final day = j.day.isAfter(today) ? today : j.day;
  pushPage<void>(context, _PeriodEditor(entry, day));
}

class _PeriodEditor extends StatefulWidget {
  final Json? entry;
  final DateTime day;
  const _PeriodEditor(this.entry, this.day);
  @override
  State<_PeriodEditor> createState() => _PeriodEditorState();
}

class _PeriodEditorState extends State<_PeriodEditor> {
  late final DateTime today = DateUtils.dateOnly(DateTime.now());
  late DateTime start = widget.entry == null
      ? widget.day
      : dateOf(widget.entry!['date']);
  late bool ongoing = widget.entry == null
      ? start == today
      : widget.entry!['end'] == null;
  late DateTime end = widget.entry?['end'] == null
      ? (widget.entry == null ? widget.day : today)
      : dateOf(widget.entry!['end']);
  late String flow = widget.entry?['flow'] ?? 'medium';
  late final Json overrides = {...?widget.entry?['flows']};
  late final note = TextEditingController(text: widget.entry?['note'] ?? '');
  bool busy = false;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _chooseDate(bool first) async {
    final d = await pickDate(context, first ? start : end, last: today);
    if (mounted && d != null) {
      setState(() {
        if (first) {
          start = d;
          if (end.isBefore(start)) end = start;
        } else {
          end = d;
        }
      });
    }
  }

  String? _invalid(Journal j) {
    if (!ongoing && end.isBefore(start)) {
      return j.t(
        'Das Ende liegt vor dem Beginn.',
        'End date precedes start date.',
      );
    }
    if (!ongoing && calendarDays(iso(start), iso(end)) >= 365) {
      return j.t(
        'Bitte höchstens 365 Tage auswählen.',
        'Please select at most 365 days.',
      );
    }
    for (final p in j.periods) {
      if (p['id'] == widget.entry?['id']) continue;
      if ((ongoing || iso(end).compareTo(p['date']) >= 0) &&
          (p['end'] == null || iso(start).compareTo(p['end']) <= 0)) {
        final conflict = _range(p['date'], p['end'], j.en);
        return j.t(
          'Überschneidung mit $conflict. Wähle andere Tage oder bearbeite den vorhandenen Eintrag.',
          'Overlap with $conflict. Choose other dates or edit the existing entry.',
        );
      }
    }
    return null;
  }

  Future<void> _save(Journal j) async {
    if (busy || _invalid(j) != null) return;
    final cleaned = <String, dynamic>{...overrides}
      ..removeWhere(
        (d, v) =>
            iso(start).compareTo(d) > 0 ||
            !ongoing && iso(end).compareTo(d) < 0,
      );
    if (cleaned.length < overrides.length) {
      final ok = await confirm(
        context,
        j.t('Zeitraum ändern?', 'Change dates?'),
        j.t(
          'Tageswerte außerhalb des Zeitraums werden entfernt.',
          'Daily values outside this period will be removed.',
        ),
        action: j.t('Speichern', 'Save'),
      );
      if (!ok || !mounted) return;
    }
    setState(() => busy = true);
    final entry = <String, dynamic>{
      'id': widget.entry?['id'] ?? uid(),
      'kind': 'period',
      'date': iso(start),
      'time': '00:00',
      'end': ongoing ? null : iso(end),
      'flow': flow,
      'note': note.text.trim(),
      if (cleaned.isNotEmpty) 'flows': cleaned,
    };
    final ok = await j.save(entry);
    if (!mounted) return;
    if (ok) {
      if (!isOn(entry, j.date)) j.select(start);
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> _delete(Journal j) async {
    final e = widget.entry!;
    if (busy ||
        !await confirm(
          context,
          j.t('Periode löschen?', 'Delete period?'),
          _range(e['date'], e['end'], j.en),
          action: j.t('Löschen', 'Delete'),
          danger: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() => busy = true);
    final ok = await j.remove(e['id']);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final creating = widget.entry == null;
    final error = _invalid(j);
    final keys = overrides.keys.toList()..sort();
    final count = calendarDays(iso(start), iso(ongoing ? today : end)) + 1;
    Widget choose(bool first) => ListTile(
      leading: const Icon(Icons.calendar_today_outlined, color: rose),
      title: Text(
        first ? j.t('Beginn', 'Start') : j.t('Letzter Tag', 'Last day'),
        style: _caption,
      ),
      subtitle: Text(displayDate(first ? start : end, j.en), style: _bold),
      trailing: const Icon(Icons.expand_more_rounded),
      onTap: () => _chooseDate(first),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          creating
              ? j.t('Periode eintragen', 'Log period')
              : j.t('Periode bearbeiten', 'Edit period'),
        ),
        actions: [
          if (!creating)
            IconButton(
              tooltip: j.t('Periode löschen', 'Delete period'),
              onPressed: busy ? null : () => _delete(j),
              icon: const Icon(Icons.delete_outline_rounded, color: rose),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton(
          onPressed: busy || error != null ? null : () => _save(j),
          child: Text(j.t('Speichern', 'Save')),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                choose(true),
                const Divider(height: 1),
                SwitchListTile(
                  value: ongoing,
                  activeTrackColor: rose,
                  title: Text(j.t('Dauert noch an', 'Still ongoing')),
                  onChanged: (v) => setState(() => ongoing = v),
                ),
                if (!ongoing) choose(false),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            )
          else
            Text(_days(count, j.en), style: _caption),
          SectionTitle(j.t('Blutungsstärke', 'Flow')),
          _FlowChoice(flow, (v) => setState(() => flow = v)),
          const SizedBox(height: 4),
          Text(
            j.t(
              'Nach dem Speichern kannst du einzelne Tage im Kalender anpassen. Diese Tageswerte haben Vorrang.',
              'After saving, adjust individual days in the calendar. These daily values take priority.',
            ),
            style: _caption,
          ),
          if (flow == 'spotting')
            Text(
              j.t(
                'Reines Spotting zählt nicht als Zyklusbeginn.',
                'Spotting alone does not count as a cycle start.',
              ),
              style: _caption,
            ),
          const SizedBox(height: 16),
          TextField(
            controller: note,
            minLines: 3,
            maxLines: 8,
            maxLength: 10000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: j.t('Notiz (optional)', 'Note (optional)'),
              alignLabelWithHint: true,
            ),
          ),
          if (keys.isNotEmpty) ...[
            SectionTitle(j.t('Tageswerte', 'Daily values')),
            for (final key in keys)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_date(key, j.en)),
                subtitle: Text(flowName(overrides[key], j.en)),
                trailing: IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: j.t('Tageswert zurücksetzen', 'Reset daily value'),
                  onPressed: () => setState(() => overrides.remove(key)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
