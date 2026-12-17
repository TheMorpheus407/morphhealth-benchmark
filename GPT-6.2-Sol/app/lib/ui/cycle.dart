import 'package:flutter/material.dart';

import '../tracking/tracking.dart';
import 'common.dart';

const _flows = {
  'spotting': ('Schmierblutung (Spotting)', 'Spotting', Color(0xff9c5669)),
  'light': ('Leicht', 'Light', Color(0xff905464)),
  'medium': ('Mittel', 'Moderate', Color(0xff883952)),
  'heavy': ('Stark', 'Heavy', Color(0xff642840)),
};

String flowName(BuildContext context, String flow) {
  final label = _flows[flow]!;
  return tr(context, label.$1, label.$2);
}

String periodLabel(BuildContext context, Json period) {
  final start = displayDate(context, period['start'] as String);
  final end = period['end'] as String?;
  if (end == null) return '$start · ${tr(context, 'offen', 'open')}';
  if (end == period['start']) return start;
  return '$start – ${displayDate(context, end)}';
}

class PeriodTile extends StatelessWidget {
  const PeriodTile({super.key, required this.period, this.selectedDate});
  final Json period;
  final String? selectedDate;

  @override
  Widget build(BuildContext context) {
    final flows = period['flows'] as Json;
    final flow = flows[selectedDate] as String?;
    final note = period['note'] as String?;
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.water_drop_outlined,
          color: flow == null ? const Color(0xff883952) : _flows[flow]!.$3,
        ),
        title: Text(periodLabel(context, period)),
        subtitle: flow != null || (note != null && note.isNotEmpty)
            ? Text(
                [
                  if (flow != null) flowName(context, flow),
                  if (note != null && note.isNotEmpty) note,
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            openPeriodEditor(context, period: period, date: selectedDate),
      ),
    );
  }
}

Future<void> openPeriodEditor(
  BuildContext context, {
  Json? period,
  String? date,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        _PeriodEditor(period: period, date: date ?? AppState.of(context).date),
  ),
);

class CyclePage extends StatefulWidget {
  const CyclePage({
    super.key,
    required this.openDay,
    required this.openSymptoms,
  });
  final VoidCallback openDay;
  final VoidCallback openSymptoms;

  @override
  State<CyclePage> createState() => _CyclePageState();
}

class _CyclePageState extends State<CyclePage> {
  DateTime? _month;
  String? _lastDate;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final date = AppState.of(context).date;
    if (_lastDate == date) return;
    _lastDate = date;
    final parsed = DateTime.parse(date);
    _month = DateTime(parsed.year, parsed.month);
  }

  void moveMonth(int delta) {
    final month = _month!;
    final next = DateTime(month.year, month.month + delta);
    if (next.year < 1 || next.year > 9999) return;
    setState(() => _month = next);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final month = _month!;
    final date = state.date;
    final estimate = cycleForecast(state.doc, date, today: state.today);
    final periods = periodsForDay(state.doc, date, today: state.today);
    final symptoms = state.onDay('symptoms', date);
    return ListView(
      padding: pagePadding,
      children: [
        Text(
          tr(context, 'Zykluskalender', 'Cycle calendar'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 16),
        _MonthCalendar(
          month: month,
          estimate: estimate,
          onPrevious: month.year == 1 && month.month == 1
              ? null
              : () => moveMonth(-1),
          onNext: month.year == 9999 && month.month == 12
              ? null
              : () => moveMonth(1),
          select: (day) {
            state.setDate(day);
            final parsed = DateTime.parse(day);
            setState(() => _month = DateTime(parsed.year, parsed.month));
          },
        ),
        const SizedBox(height: 12),
        _CycleEstimate(estimate: estimate),
        const SizedBox(height: 24),
        SectionHeading(
          title: tr(context, 'Ausgewählter Tag', 'Selected day'),
          subtitle: fullDate(context, date),
          trailing: IconButton(
            tooltip: tr(context, 'Tagesdetail öffnen', 'Open day details'),
            onPressed: widget.openDay,
            icon: const Icon(Icons.open_in_new, size: 20),
          ),
        ),
        const SizedBox(height: 10),
        for (final period in periods)
          PeriodTile(period: period, selectedDate: date),
        if (symptoms.isEmpty)
          Text(
            tr(context, 'Keine Symptome eingetragen', 'No symptoms recorded'),
            style: const TextStyle(color: quietInk),
          ),
        for (final symptom in symptoms)
          TrackEntryTile(kind: 'symptoms', entry: symptom),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              onPressed: () => openPeriodEditor(context, date: date),
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'Periode', 'Period')),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  openEntryEditor(context, kind: 'symptoms', date: date),
              icon: const Icon(Icons.add),
              label: Text(tr(context, 'Symptom', 'Symptom')),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const _PeriodHistory()),
              ),
              icon: const Icon(Icons.history),
              label: Text(tr(context, 'Periodenhistorie', 'Period history')),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => _CycleTrends(openDay: widget.openDay),
                ),
              ),
              icon: const Icon(Icons.timeline),
              label: Text(tr(context, 'Zyklusverlauf', 'Cycle trends')),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: widget.openSymptoms,
          icon: const Icon(Icons.spa_outlined),
          label: Text(tr(context, 'Symptomverlauf', 'Symptom trends')),
        ),
      ],
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.estimate,
    required this.onPrevious,
    required this.onNext,
    required this.select,
  });
  final DateTime month;
  final Json estimate;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final ValueChanged<String> select;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final labels = MaterialLocalizations.of(context);
    final firstWeekday = labels.firstDayOfWeekIndex;
    final offset = (month.weekday % 7 - firstWeekday + 7) % 7;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final weeks = (days + offset + 6) ~/ 7;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: tr(context, 'Vorheriger Monat', 'Previous month'),
                  onPressed: onPrevious,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () async {
                      final selected = await pickDay(context, dayString(month));
                      if (selected != null && context.mounted) select(selected);
                    },
                    child: Text(
                      labels.formatMonthYear(month),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr(context, 'Nächster Monat', 'Next month'),
                  onPressed: onNext,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Row(
              children: List.generate(
                7,
                (i) => Expanded(
                  child: Text(
                    labels.narrowWeekdays[(i + firstWeekday) % 7],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: quietInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            for (var week = 0; week < weeks; week++)
              Row(
                children: List.generate(7, (i) {
                  final ordinal = week * 7 + i - offset + 1;
                  if (ordinal < 1 || ordinal > days) {
                    return const Expanded(child: SizedBox(height: 48));
                  }
                  final day = dayString(
                    DateTime(month.year, month.month, ordinal),
                  );
                  final periods = periodsForDay(
                    state.doc,
                    day,
                    today: state.today,
                  );
                  final flows = periods
                      .map((p) => (p['flows'] as Json)[day] as String?)
                      .whereType<String>();
                  final flow = flows.isEmpty ? null : flows.first;
                  final hasSymptom = state.onDay('symptoms', day).isNotEmpty;
                  final earliest = estimate['earliest'] as String?;
                  final latest = estimate['latest'] as String?;
                  final expected =
                      earliest != null &&
                      latest != null &&
                      day.compareTo(earliest) >= 0 &&
                      day.compareTo(latest) <= 0;
                  final selected = state.date == day;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      onTap: () => select(day),
                      selected: selected,
                      label: [
                        fullDate(context, day),
                        if (periods.isNotEmpty)
                          tr(context, 'Periode', 'Period'),
                        if (flow != null) flowName(context, flow),
                        if (hasSymptom) tr(context, 'Symptome', 'Symptoms'),
                        if (expected)
                          tr(context, 'Geschätzter Beginn', 'Estimated start'),
                      ].join(', '),
                      child: ExcludeSemantics(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => select(day),
                          child: SizedBox(
                            height: 48,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  width: 38,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(11),
                                    color: selected
                                        ? green
                                        : periods.isNotEmpty
                                        ? paleRose
                                        : null,
                                    border: !selected && expected
                                        ? Border.all(
                                            color: const Color(0xff986477),
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    '$ordinal',
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : flow == null
                                          ? ink
                                          : _flows[flow]!.$3,
                                      fontWeight: selected || day == state.today
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                      decoration:
                                          day == state.today && !selected
                                          ? TextDecoration.underline
                                          : null,
                                    ),
                                  ),
                                ),
                                if (hasSymptom)
                                  Positioned(
                                    bottom: 8,
                                    child: Container(
                                      width: 4,
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xff654587),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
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
            const SizedBox(height: 7),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 6,
              children: [
                _Legend(
                  color: paleRose,
                  label: tr(context, 'Periode', 'Period'),
                ),
                if (estimate['status'] == 'estimate')
                  _Legend(
                    color: const Color(0xff986477),
                    outline: true,
                    label: tr(context, 'Einschätzung', 'Estimate'),
                  ),
                _Legend(
                  color: const Color(0xff654587),
                  dot: true,
                  label: tr(context, 'Symptom', 'Symptom'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.dot = false,
    this.outline = false,
  });
  final Color color;
  final String label;
  final bool dot;
  final bool outline;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: dot ? 6 : 12,
        height: dot ? 6 : 12,
        decoration: BoxDecoration(
          shape: dot ? BoxShape.circle : BoxShape.rectangle,
          color: outline ? null : color,
          border: outline ? Border.all(color: color) : null,
          borderRadius: dot ? null : BorderRadius.circular(3),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelMedium),
    ],
  );
}

class _CycleEstimate extends StatelessWidget {
  const _CycleEstimate({required this.estimate});
  final Json estimate;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final status = estimate['status'];
    final days = estimate['cycleDays'];
    final samples = estimate['sampleCount'];
    final start = estimate['start'] as String?;
    final earliest = estimate['earliest'] as String?;
    final latest = estimate['latest'] as String?;
    if (status == 'disabled') return const SizedBox.shrink();
    final hasEstimate =
        status == 'estimate' &&
        start != null &&
        earliest != null &&
        latest != null;
    return Card(
      color: const Color(0xfff2e8eb),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            const Icon(Icons.calendar_month_outlined, color: Color(0xff74445a)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr(
                      context,
                      'Persönliche Einschätzung',
                      'Personal estimate',
                    ),
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hasEstimate
                        ? '${displayDate(context, earliest)} – ${displayDate(context, latest)}'
                        : tr(
                            context,
                            'Erfasse mindestens zwei Periodenbeginne für eine Einschätzung.',
                            'Record at least two period starts to see an estimate.',
                          ),
                  ),
                  if (estimate['overdue'] == true)
                    Text(
                      tr(
                        context,
                        'Zeitfenster liegt zurück',
                        'Estimated window has passed',
                      ),
                      style: const TextStyle(color: quietInk),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: tr(context, 'Einschätzung erklären', 'Explain estimate'),
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: Text(
                    tr(
                      dialog,
                      'So entsteht die Einschätzung',
                      'How the estimate works',
                    ),
                  ),
                  content: SingleChildScrollView(
                    child: Text(
                      [
                        tr(
                          dialog,
                          'MorphHealth betrachtet die Abstände zwischen deinen aufgezeichneten Periodenbeginnen. Es verwendet den mittleren Abstand (Median) der bis zu sechs jüngsten Intervalle. Die Streuung deiner Abstände bestimmt das angezeigte Zeitfenster. Lücken in deiner Aufzeichnung können die Einschätzung beeinflussen.',
                          'MorphHealth measures the time between your recorded period starts. It uses the median of up to six recent intervals. The variation in those intervals determines the displayed window. Gaps in your records can affect the estimate.',
                        ),
                        if (hasEstimate)
                          tr(
                            dialog,
                            'Für ${displayDate(dialog, state.date)} fließen $samples Abstände ein. Der typische Abstand liegt bei $days Tagen, die Schätzung bei ${displayDate(dialog, start)}.',
                            '${displayDate(dialog, state.date)} uses $samples intervals. The typical interval is $days days and the estimated start is ${displayDate(dialog, start)}.',
                          ),
                        tr(
                          dialog,
                          'Das Zeitfenster dient der persönlichen Planung. Der tatsächliche Beginn kann früher oder später sein.',
                          'Use the window for personal planning. The actual start may be earlier or later.',
                        ),
                      ].join('\n\n'),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: Text(tr(dialog, 'Schließen', 'Close')),
                    ),
                  ],
                ),
              ),
              icon: const Icon(Icons.info_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _CycleTrends extends StatefulWidget {
  const _CycleTrends({required this.openDay});
  final VoidCallback openDay;

  @override
  State<_CycleTrends> createState() => _CycleTrendsState();
}

class _CycleTrendsState extends State<_CycleTrends> {
  int _length = 7;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final tiles = <Widget>[];
    final end = state.date;
    var date = end;
    var first = end;
    for (var index = 0; index < _length; index++) {
      final current = date;
      first = current;
      final periods = periodsForDay(state.doc, current, today: state.today);
      final symptomCount = state.onDay('symptoms', current).length;
      if (periods.isNotEmpty || symptomCount > 0) {
        final flows = {
          for (final period in periods)
            if ((period['flows'] as Json)[current] case final String flow)
              flowName(context, flow),
        };
        final labels = [
          if (flows.isNotEmpty)
            flows.join(', ')
          else if (periods.isNotEmpty)
            tr(context, 'Periode', 'Period'),
          if (symptomCount > 0)
            symptomCount == 1
                ? tr(context, '1 Symptom', '1 symptom')
                : tr(
                    context,
                    '$symptomCount Symptome',
                    '$symptomCount symptoms',
                  ),
        ];
        tiles.add(
          Card(
            child: ListTile(
              leading: Icon(
                periods.isEmpty
                    ? Icons.spa_outlined
                    : Icons.water_drop_outlined,
                color: periods.isEmpty
                    ? const Color(0xff654587)
                    : const Color(0xff883952),
              ),
              title: Text(displayDate(context, current)),
              subtitle: Text(labels.join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                state.setDate(current);
                widget.openDay();
              },
            ),
          ),
        );
      }
      if (!canShiftDay(date, -1)) break;
      date = shiftDay(date, -1);
    }
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Zyklusverlauf', 'Cycle trends'))),
      body: ListView(
        padding: pagePadding.add(
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          const DayBar(),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: 7,
                  label: Text(tr(context, '7 Tage', '7 days')),
                ),
                ButtonSegment(
                  value: 28,
                  label: Text(tr(context, '28 Tage', '28 days')),
                ),
              ],
              selected: {_length},
              onSelectionChanged: (selected) =>
                  setState(() => _length = selected.first),
            ),
          ),
          const SizedBox(height: 14),
          SectionHeading(
            title: tr(context, 'Perioden und Symptome', 'Periods and symptoms'),
            subtitle:
                '${displayDate(context, first)} – ${displayDate(context, end)}',
          ),
          const SizedBox(height: 8),
          if (tiles.isEmpty)
            EmptyState(
              icon: Icons.timeline,
              title: tr(
                context,
                'Keine Einträge im Zeitraum',
                'No records in this period',
              ),
            ),
          ...tiles,
        ],
      ),
    );
  }
}

class _PeriodHistory extends StatelessWidget {
  const _PeriodHistory();

  @override
  Widget build(BuildContext context) {
    final periods = [...AppState.of(context).rows('periods')]
      ..sort((a, b) => (b['start'] as String).compareTo(a['start'] as String));
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Periodenhistorie', 'Period history')),
      ),
      body: periods.isEmpty
          ? Padding(
              padding: pagePadding.add(
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              ),
              child: EmptyState(
                icon: Icons.history,
                title: tr(
                  context,
                  'Keine Perioden erfasst',
                  'No recorded periods',
                ),
                action: FilledButton.icon(
                  onPressed: () => openPeriodEditor(context),
                  icon: const Icon(Icons.add),
                  label: Text(tr(context, 'Periode erfassen', 'Record period')),
                ),
              ),
            )
          : ListView.builder(
              padding: pagePadding.add(
                EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              ),
              itemCount: periods.length,
              itemBuilder: (_, i) => PeriodTile(period: periods[i]),
            ),
    );
  }
}

class _PeriodEditor extends StatefulWidget {
  const _PeriodEditor({required this.date, this.period});
  final String date;
  final Json? period;

  @override
  State<_PeriodEditor> createState() => _PeriodEditorState();
}

class _PeriodEditorState extends State<_PeriodEditor> {
  late String _start = widget.period?['start'] as String? ?? widget.date;
  late String? _end = widget.period != null
      ? widget.period!['end'] as String?
      : widget.date.compareTo(dayString(DateTime.now())) < 0
      ? widget.date
      : null;
  late final Map<String, String> _flowsByDay =
      (widget.period?['flows'] as Json? ?? {}).cast<String, String>().map(
        (k, v) => MapEntry(k, v),
      );
  late final TextEditingController _note = TextEditingController(
    text: widget.period?['note'] as String?,
  );
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _changeDate(bool start) async {
    final picked = await pickDay(context, start ? _start : (_end ?? _start));
    if (picked == null || !mounted) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _flow({String? editDay}) async {
    final today = AppState.of(context).today;
    final defaultDate =
        widget.date.compareTo(_start) >= 0 &&
            widget.date.compareTo(_end ?? today) <= 0
        ? widget.date
        : _start;
    var day = editDay ?? defaultDate;
    var strength = _flowsByDay[day] ?? 'medium';
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(tr(context, 'Blutungsstärke', 'Flow intensity')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                onPressed: editDay != null
                    ? null
                    : () async {
                        final date = await pickDay(context, day);
                        if (date != null && context.mounted) {
                          update(() => day = date);
                        }
                      },
                icon: const Icon(Icons.calendar_today_outlined),
                label: Text(displayDate(context, day)),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: strength,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: tr(context, 'Stärke', 'Intensity'),
                ),
                items: [
                  for (final item in _flows.keys)
                    DropdownMenuItem(
                      value: item,
                      child: Text(flowName(context, item)),
                    ),
                ],
                onChanged: (value) => strength = value!,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(tr(dialog, 'Abbrechen', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, (day, strength)),
              child: Text(tr(dialog, 'Übernehmen', 'Apply')),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _flowsByDay[result.$1] = result.$2);
    }
  }

  Future<void> _save() async {
    final state = AppState.of(context);
    final end = _end;
    final labels = [
      if (_start.compareTo(state.today) > 0 ||
          (end != null && end.compareTo(state.today) > 0))
        tr(
          context,
          'Wähle einen vergangenen oder heutigen Tag.',
          'Choose today or a past date.',
        ),
      if (end != null && end.compareTo(_start) < 0)
        tr(
          context,
          'Das Ende muss am oder nach dem Beginn liegen.',
          'The end must be on or after the start.',
        ),
      if (_flowsByDay.keys.any((day) => day.compareTo(state.today) > 0))
        tr(
          context,
          'Wähle für die Blutungsangaben vergangene oder heutige Tage.',
          'Choose today or a past date for flow records.',
        ),
    ];
    if (labels.isNotEmpty) {
      message(context, labels.first);
      return;
    }
    await _persist(
      () => state.put('periods', {
        'id': widget.period?['id'] ?? newId(),
        'start': _start,
        'end': end,
        'flows': Map<String, String>.of(_flowsByDay),
        if (_note.text.trim().isNotEmpty) 'note': _note.text.trim(),
      }),
    );
  }

  Future<void> _persist(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        message(
          context,
          tr(
            context,
            'Die Änderung konnte nicht gespeichert werden.',
            'The change could not be saved.',
          ),
        );
      }
    }
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    final confirmed = await confirmAction(
      context,
      title: tr(context, 'Periode löschen?', 'Delete period?'),
      description: tr(
        context,
        'Die Periode und ihre Blutungsangaben werden gelöscht.',
        'The period and its flow records will be deleted.',
      ),
      action: tr(context, 'Löschen', 'Delete'),
      destructive: true,
    );
    if (confirmed && mounted) {
      await _persist(
        () => state.remove('periods', widget.period!['id'] as String),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _flowsByDay.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.period == null
              ? tr(context, 'Periode erfassen', 'Record period')
              : tr(context, 'Periode bearbeiten', 'Edit period'),
        ),
        actions: [
          if (widget.period != null)
            IconButton(
              tooltip: tr(context, 'Periode löschen', 'Delete period'),
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: pagePadding.add(
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(tr(context, 'Beginn', 'Start')),
                  subtitle: Text(displayDate(context, _start)),
                  onTap: _busy ? null : () => _changeDate(true),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: Text(tr(context, 'Ende', 'End')),
                  subtitle: Text(
                    _end == null
                        ? tr(context, 'Noch offen', 'Still open')
                        : displayDate(context, _end!),
                  ),
                  onTap: _busy ? null : () => _changeDate(false),
                  trailing: _end == null
                      ? null
                      : IconButton(
                          tooltip: tr(
                            context,
                            'Ende entfernen',
                            'Remove end date',
                          ),
                          onPressed: _busy
                              ? null
                              : () => setState(() => _end = null),
                          icon: const Icon(Icons.clear),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _note,
            enabled: !_busy,
            maxLines: 4,
            maxLength: 10000,
            decoration: InputDecoration(
              labelText: tr(context, 'Notiz (optional)', 'Note (optional)'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          SectionHeading(
            title: tr(context, 'Blutungsstärke', 'Flow intensity'),
          ),
          const SizedBox(height: 8),
          for (final date in sorted)
            Card(
              child: ListTile(
                title: Text(displayDate(context, date)),
                subtitle: Text(flowName(context, _flowsByDay[date]!)),
                onTap: _busy ? null : () => _flow(editDay: date),
                trailing: IconButton(
                  tooltip: tr(
                    context,
                    'Blutungsangabe entfernen',
                    'Remove flow record',
                  ),
                  onPressed: _busy
                      ? null
                      : () => setState(() => _flowsByDay.remove(date)),
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _flow(),
              icon: const Icon(Icons.add),
              label: Text(
                tr(context, 'Blutungstag hinzufügen', 'Add a flow record'),
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.check),
            label: Text(tr(context, 'Speichern', 'Save')),
          ),
        ],
      ),
    );
  }
}
