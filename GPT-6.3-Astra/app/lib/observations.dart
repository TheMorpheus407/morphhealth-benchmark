import 'ui.dart';

void addSymptom(BuildContext context, {DateTime? day}) => pushPage(
  context,
  _Observation(symptom: true, day: day ?? Journal.of(context).day),
);
void addWeight(BuildContext context) => pushPage(
  context,
  _Observation(symptom: false, day: Journal.of(context).day),
);
void editObservation(BuildContext context, Json entry) => pushPage(
  context,
  _Observation(
    symptom: entry['kind'] == 'symptom',
    day: dateOf(entry['date']),
    entry: entry,
  ),
);

class _Observation extends StatefulWidget {
  final DateTime day;
  final bool symptom;
  final Json? entry;
  const _Observation({required this.day, required this.symptom, this.entry});
  @override
  State<_Observation> createState() => _ObservationState();
}

class _ObservationState extends State<_Observation> {
  Json? get e => widget.entry;
  bool get symptom => widget.symptom;
  late DateTime day = widget.day;
  late String time = e?['time'] ?? clockTime(DateTime.now());
  late int intensity = e?['intensity'] ?? 5;
  final input = TextEditingController();
  late final note = TextEditingController(text: e?['note']);
  String? unit;
  bool busy = false;
  String? error;
  num? originalKg;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (unit != null) return;
    final j = Journal.of(context);
    unit = j.settings['unit'];
    if (e != null) {
      if (symptom) {
        input.text = e!['name'];
      } else {
        originalKg = e!['kg'];
        input.text = weightValue(originalKg!, j, 4);
      }
    }
  }

  @override
  void dispose() {
    input.dispose();
    note.dispose();
    super.dispose();
  }

  num? get kg {
    if (originalKg != null) return originalKg;
    final v = number(input.text);
    return v == null
        ? null
        : unit == 'lb'
        ? v * 0.45359237
        : v;
  }

  void changeUnit(String value, Journal j) {
    if (value == unit) return;
    final k = kg;
    setState(() {
      unit = value;
      if (k != null && k > 0) {
        originalKg = k;
        input.text = displayNum(unit == 'lb' ? k / 0.45359237 : k, j.en, 4);
      }
    });
  }

  Future<void> save() async {
    if (busy) return;
    final j = Journal.of(context);
    final k = kg;
    final name = input.text.trim();
    if (symptom ? name.isEmpty : k == null || k < .001 || k > 2000) {
      setState(
        () => error = symptom
            ? j.t('Bitte Namen eintragen.', 'Enter a name.')
            : j.t(
                'Gewicht zwischen 0,001 und 2.000 kg eingeben.',
                'Enter a weight between 0.001 and 2,000 kg.',
              ),
      );
      return;
    }
    setState(() => busy = true);
    final ok = await j.save({
      'id': e?['id'] ?? uid(),
      'kind': symptom ? 'symptom' : 'weight',
      'date': iso(day),
      'time': time,
      if (symptom) ...{
        'name': name,
        'note': note.text.trim(),
        'intensity': intensity,
      } else
        'kg': k,
    });
    if (!mounted) return;
    if (ok) {
      j.select(day);
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  Future<void> remove() async {
    final j = Journal.of(context);
    if (!await confirm(
      context,
      j.t('Eintrag löschen?', 'Delete entry?'),
      j.t(
        'Dies kann nicht rückgängig gemacht werden.',
        'This cannot be undone.',
      ),
      danger: true,
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => busy = true);
    if (await j.remove(e!['id']) && mounted) Navigator.pop(context);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    final names = <String>{};
    if (symptom) {
      for (final entry in j.entries.reversed) {
        if (entry['kind'] == 'symptom') names.add(entry['name']);
        if (names.length >= 8) break;
      }
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(symptom ? t('Symptom', 'Symptom') : t('Gewicht', 'Weight')),
        actions: [
          if (e != null)
            IconButton(
              tooltip: t('Löschen', 'Delete'),
              onPressed: busy ? null : remove,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 40),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (symptom) ...[
                  TextField(
                    controller: input,
                    textCapitalization: TextCapitalization.sentences,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: t('Name des Symptoms', 'Symptom name'),
                      errorText: error,
                      counterText: '',
                    ),
                  ),
                  if (names.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final name in names)
                          ActionChip(
                            label: Text(name, overflow: TextOverflow.ellipsis),
                            onPressed: () => setState(() {
                              input.text = name;
                              error = null;
                            }),
                          ),
                      ],
                    ),
                  ],
                  SectionTitle(
                    t('Intensität', 'Intensity'),
                    trailing: Text(
                      '$intensity / 10',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: violet,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  Slider(
                    semanticFormatterCallback: (v) => t(
                      'Intensität ${v.round()} von 10',
                      'Intensity ${v.round()} out of 10',
                    ),
                    activeColor: violet,
                    min: 0,
                    max: 10,
                    divisions: 10,
                    value: intensity.toDouble(),
                    label: '$intensity',
                    onChanged: (v) => setState(() => intensity = v.round()),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: Text(t('0 · Keine', '0 · None'))),
                      Flexible(
                        child: Text(
                          t('10 · Sehr stark', '10 · Severe'),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: note,
                    keyboardType: TextInputType.multiline,
                    minLines: 2,
                    maxLines: 6,
                    maxLength: 10000,
                    decoration: InputDecoration(
                      labelText: t('Notiz (optional)', 'Note (optional)'),
                      alignLabelWithHint: true,
                      counterText: '',
                    ),
                  ),
                ] else ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'kg', label: Text('kg')),
                      ButtonSegment(value: 'lb', label: Text('lb')),
                    ],
                    selected: {unit!},
                    onSelectionChanged: (v) => changeUnit(v.first, j),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: input,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      originalKg = null;
                      if (error != null) setState(() => error = null);
                    },
                    style: Theme.of(context).textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: t('Gewicht', 'Weight'),
                      suffixText: unit,
                      errorText: error,
                      errorMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t(
                      'Anzeige in ${j.settings["unit"]} · In den Einstellungen änderbar.',
                      'Display in ${j.settings["unit"]} · Change in settings.',
                    ),
                    style: const TextStyle(color: muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          Panel(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(displayDate(day, j.en)),
                  trailing: const Icon(Icons.expand_more),
                  onTap: () async {
                    final d = await pickDate(context, day);
                    if (d != null && mounted) setState(() => day = d);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text(time),
                  trailing: const Icon(Icons.expand_more),
                  onTap: () async {
                    final v = await pickTime(context, time);
                    if (v != null && mounted) setState(() => time = v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: busy ? null : save,
            icon: const Icon(Icons.check),
            label: Text(t('Speichern', 'Save')),
          ),
        ],
      ),
    );
  }
}
