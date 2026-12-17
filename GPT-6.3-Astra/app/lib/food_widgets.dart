part of 'food_ui.dart';

const _meals = ['breakfast', 'lunch', 'dinner', 'snack'];

String mealName(String meal, bool en) => switch (meal) {
  'breakfast' => en ? 'Breakfast' : 'Frühstück',
  'lunch' => en ? 'Lunch' : 'Mittagessen',
  'dinner' => en ? 'Dinner' : 'Abendessen',
  _ => 'Snack',
};

String _unit(String unit, bool en, [num? amount]) {
  if (unit != 'serving') return unit;
  if (amount == 1) return en ? 'serving' : 'Portion';
  return en ? 'servings' : 'Portionen';
}

String _input(num? value, bool en) {
  if (value == null) return '';
  var display = value.toString().replaceFirst(RegExp(r'\.0$'), '');
  // Keep tiny imported values editable by the decimal keyboard, without
  // changing their precision when another field is saved.
  if (display.contains('e-')) {
    final parts = display.split('e-');
    display =
        '0.${"0" * (int.parse(parts.last) - 1)}${parts.first.replaceAll('.', '')}';
  }
  return en ? display : display.replaceAll('.', ',');
}

String _quantity(Json entry, bool en) =>
    '${displayNum(entry["amount"], en, 4)} ${_unit(entry["unit"], en, entry["amount"])}';

String _source(Json food, bool en) => [
  if (food['brand'] != null) food['brand'],
  if (food['barcode'] != null) food['barcode'],
  if (food['source'] == 'off')
    'Open Food Facts · ODbL'
  else
    (en ? 'My food' : 'Eigenes Lebensmittel'),
].join(' · ');

class _Values {
  final Json values;
  final List estimated;
  final Json missing;
  _Values(this.values, {this.estimated = const [], this.missing = const {}});

  factory _Values.day(Json day) => _Values(
    day['totals'],
    estimated: day['estimated'],
    missing: day['missing'],
  );
  factory _Values.food(Json food) =>
      _Values(food['nutrients'], estimated: food['estimated'] ?? const []);
  factory _Values.entry(Json entry) => _Values(
    mealNutrients(entry),
    estimated: entry['food']['estimated'] ?? const [],
  );

  bool partial(String key) => (missing[key] ?? 0) > 0 && values[key] != null;

  String value(String key, bool en) {
    final num? n = values[key];
    if (n == null) return '—';
    return '${estimated.contains(key) ? "≈ " : ""}${displayNum(n, en)} ${nutrientUnit(key)}${partial(key) ? "*" : ""}';
  }

  String legend(bool en, Iterable<String> keys) => [
    if (keys.any((key) => values[key] == null))
      en ? '— No data' : '— Keine Angabe',
    if (keys.any(estimated.contains)) en ? '≈ Estimated' : '≈ Geschätzt',
    if (keys.any(partial))
      en
          ? '* Partial total, some foods lack data'
          : '* Teilsumme, Angaben fehlen bei einzelnen Lebensmitteln',
  ].join('   ');
}

const _primaryKeys = ['kcal', 'protein', 'carbs', 'fat'];
const _groups = [
  ('Grundwerte', 'Main nutrients', 0, 4),
  ('Weitere Werte', 'Other nutrients', 4, 10),
  ('Vitamine', 'Vitamins', 10, 23),
  ('Mineralstoffe', 'Minerals', 23, 31),
];

class _Breakdown extends StatelessWidget {
  final _Values values;
  final _Values? base;
  final String? unit;

  const _Breakdown(this.values, {this.base, this.unit});

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final legend = values.legend(j.en, nutrientKeys);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (legend.isNotEmpty) _Hint(legend),
        for (final (de, en, from, to) in _groups) ...[
          SectionTitle(j.t(de, en)),
          Panel(
            child: Column(
              children: [
                if (base != null) ...[
                  Row(
                    children: [
                      const Spacer(flex: 4),
                      Expanded(
                        flex: 3,
                        child: Text(
                          '100 $unit',
                          style: _caption,
                          textAlign: TextAlign.end,
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          j.t('Eintrag', 'Entry'),
                          style: _caption,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                ],
                for (final key in nutrientKeys.getRange(from, to)) ...[
                  if (key != nutrientKeys[from]) const Divider(height: 21),
                  Row(
                    children: [
                      Expanded(flex: 4, child: Text(nutrientName(key, j.en))),
                      if (base != null)
                        Expanded(
                          flex: 3,
                          child: Text(
                            base!.value(key, j.en),
                            textAlign: TextAlign.end,
                            style: _caption,
                          ),
                        ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          values.value(key, j.en),
                          textAlign: TextAlign.end,
                          style: _bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

const _bold = TextStyle(fontWeight: FontWeight.w600);
const _caption = TextStyle(fontSize: 13, color: muted, height: 1.35);
const _gap = SizedBox(height: 12);
const _insets = EdgeInsets.fromLTRB(16, 12, 16, 40);

class _Hint extends StatelessWidget {
  final String text;
  const _Hint(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Text(text, style: _caption),
  );
}

class _Progress extends StatelessWidget {
  final num? value;
  final num? goal;
  final Color color;
  const _Progress(this.value, this.goal, {this.color = teal});
  @override
  Widget build(BuildContext context) {
    if (goal == null || value == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 3),
      child: ExcludeSemantics(
        child: LinearProgressIndicator(
          value: (value! / goal!).clamp(0, 1).toDouble(),
          borderRadius: BorderRadius.circular(9),
          backgroundColor: color.withValues(alpha: .15),
          color: color,
          minHeight: 6,
        ),
      ),
    );
  }
}

class _NutrientSummary extends StatelessWidget {
  final _Values values;
  final Json goals;
  const _NutrientSummary(this.values, {this.goals = const {}});
  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final legend = values.legend(j.en, _primaryKeys);
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final key in _primaryKeys) ...[
          if (key != 'kcal') const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  nutrientName(key, j.en),
                  style: key == 'kcal' ? _bold : null,
                ),
              ),
              Expanded(
                flex: 5,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: values.value(key, j.en),
                        style: key == 'kcal'
                            ? theme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: teal,
                              )
                            : _bold,
                      ),
                      if (goals[key] != null)
                        TextSpan(
                          text:
                              ' / ${displayNum(goals[key], j.en, 4)} ${nutrientUnit(key)}',
                          style: _caption,
                        ),
                    ],
                  ),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          _Progress(
            values.values[key],
            goals[key],
            color: switch (key) {
              'protein' => violet,
              'carbs' => blue,
              'fat' => rose,
              _ => teal,
            },
          ),
        ],
        if (legend.isNotEmpty) _Hint(legend),
      ],
    );
  }
}

class _When extends StatelessWidget {
  final DateTime day;
  final String time;
  final ValueChanged<DateTime> onDay;
  final ValueChanged<String> onTime;
  const _When(this.day, this.time, {required this.onDay, required this.onTime});

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final date = await pickDate(context, day);
            if (context.mounted && date != null) onDay(date);
          },
          icon: const Icon(Icons.calendar_today_outlined, size: 18),
          label: Text(displayDate(day, j.en)),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final selected = await pickTime(context, time);
            if (context.mounted && selected != null) onTime(selected);
          },
          icon: const Icon(Icons.schedule, size: 18),
          label: Text(time),
        ),
      ],
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final String? suffix;
  final TextEditingController controller;
  final num min;
  final num max;
  final bool optional;
  final ValueChanged<String>? onChanged;
  final bool autofocus;
  final bool last;
  const _NumberField({
    super.key,
    required this.label,
    this.suffix,
    required this.controller,
    this.min = .0001,
    this.max = 1000000,
    this.optional = false,
    this.onChanged,
    this.autofocus = false,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      autofocus: autofocus,
      textInputAction: last ? TextInputAction.done : TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        errorMaxLines: 3,
      ),
      validator: (s) {
        if (optional && (s ?? '').trim().isEmpty) return null;
        final n = number(s ?? '');
        if (n == null || !n.isFinite || n < min || n > max) {
          return '${j.t("Zahl", "Number")} ${displayNum(min, j.en, 4)} – ${displayNum(max, j.en, 4)}';
        }
        return null;
      },
      onChanged: onChanged,
      selectAllOnFocus: true,
    );
  }
}

bool _valid(GlobalKey<FormState> form) {
  final invalid = form.currentState!.validateGranularly();
  if (invalid.isEmpty) return true;
  final first = invalid.first;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (first.mounted) {
      Scrollable.ensureVisible(
        first.context,
        alignment: .3,
        duration: const Duration(milliseconds: 250),
      );
    }
  });
  return false;
}

class _Commit extends StatelessWidget {
  final bool busy;
  final VoidCallback save;
  final String? label;
  final VoidCallback? remove;
  const _Commit({
    required this.busy,
    required this.save,
    this.label,
    this.remove,
  });

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final size = MediaQuery.sizeOf(context);
    return Padding(
      padding: EdgeInsets.only(bottom: size.height - inset > 320 ? inset : 0),
      child: Material(
        color: paper,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              if (remove != null) ...[
                IconButton(
                  tooltip: j.t('Löschen', 'Delete'),
                  icon: const Icon(Icons.delete_outline),
                  color: Theme.of(context).colorScheme.error,
                  onPressed: busy ? null : remove,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.check),
                  label: Text(label ?? j.t('Speichern', 'Save')),
                  onPressed: busy ? null : save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm();
  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(Journal j) async {
    if (!_valid(_form)) return;
    setState(() => _busy = true);
    final goals = <String, num>{
      for (final key in goalKeys) key: ?number(_fields[key]!.text),
    };
    final ok = await j.configure({'goals': goals});
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(j.t('Tagesziele', 'Daily goals'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: _insets,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  j.t(
                    'Alle Ziele sind freiwillig. Leere ein Feld, um das Ziel zu entfernen.',
                    'Every goal is optional. Clear a field to remove its goal.',
                  ),
                ),
                for (final key in goalKeys) ...[
                  _gap,
                  _NumberField(
                    label: nutrientName(key, j.en),
                    last: key == goalKeys.last,
                    suffix: nutrientUnit(key),
                    optional: true,
                    controller: _fields.putIfAbsent(
                      key,
                      () => TextEditingController(
                        text: _input(j.settings['goals'][key], j.en),
                      ),
                    ),
                  ),
                ],
                _gap,
                TextButton(
                  onPressed: () {
                    for (final field in _fields.values) {
                      field.clear();
                    }
                  },
                  child: Text(j.t('Alle Felder leeren', 'Clear all fields')),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _Commit(busy: _busy, save: () => _save(j)),
    );
  }
}
