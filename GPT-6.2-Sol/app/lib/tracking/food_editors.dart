import 'package:flutter/material.dart';

import '../ui/common.dart';
import 'widgets.dart';

String nutrientLabel(BuildContext context, Nutrient value) =>
    tr(context, value.de, value.en);

String nutrientAmount(BuildContext context, num? value, String unit) {
  if (value == null || !value.isFinite) return '—';
  if (value > 0 && value < .001) {
    return '< ${localizedNumber(context, .001)} $unit';
  }
  return '${localizedNumber(context, value)} $unit';
}

class NutrientValues extends StatelessWidget {
  const NutrientValues(this.values, {super.key, this.items = nutrients});

  final Json values;
  final Iterable<Nutrient> items;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Column(
      children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Text(nutrientLabel(context, item), style: style),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    nutrientAmount(
                      context,
                      values[item.key] as num?,
                      item.unit,
                    ),
                    style: style?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

Future<Json?> openCustomFoodEditor(BuildContext context, {Json? food}) {
  return Navigator.of(context).push<Json>(
    MaterialPageRoute(
      builder: (_) => _CustomFoodEditor(food: food),
      fullscreenDialog: true,
    ),
  );
}

class _CustomFoodEditor extends StatefulWidget {
  const _CustomFoodEditor({this.food});

  final Json? food;

  @override
  State<_CustomFoodEditor> createState() => _CustomFoodEditorState();
}

class _CustomFoodEditorState extends State<_CustomFoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.food?['name'] as String?,
  );
  late final _brand = TextEditingController(
    text: widget.food?['brand'] as String?,
  );
  final _portion = TextEditingController();
  final _density = TextEditingController();
  final _values = {
    for (final nutrient in nutrients) nutrient.key: TextEditingController(),
  };
  late String _basis = widget.food?['basis'] as String? ?? 'g';
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _portion.text = numberInput(context, widget.food?['portionAmount'] as num?);
    _density.text = numberInput(context, widget.food?['density'] as num?);
    final values = widget.food?['nutrients'] as Json?;
    for (final field in _values.entries) {
      field.value.text = numberInput(context, values?[field.key] as num?);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _portion.dispose();
    _density.dispose();
    for (final field in _values.values) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) {
      message(
        context,
        tr(context, 'Prüfe die markierten Felder.', 'Check the marked fields.'),
      );
      return;
    }
    final state = AppState.of(context);
    final food = <String, dynamic>{
      'id': widget.food?['id'] ?? newId(),
      'name': _name.text.trim(),
      'source': 'custom',
      'basis': _basis,
      if (widget.food?['barcode'] case final String barcode) 'barcode': barcode,
      if (_brand.text.trim().isNotEmpty) 'brand': _brand.text.trim(),
      if (parseInput(_portion.text) case final double portion)
        'portionAmount': portion,
      if (parseInput(_density.text) case final double density)
        'density': density,
      'nutrients': <String, dynamic>{
        for (final field in _values.entries)
          if (parseInput(field.value.text) case final double value)
            field.key: value,
      },
    };
    setState(() => _saving = true);
    final ok = await trackingAction(context, () => state.put('foods', food));
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(food);
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    final accepted = await confirmAction(
      context,
      title: tr(context, 'Lebensmittel löschen?', 'Delete food?'),
      description: tr(
        context,
        'Es wird aus deinen Lebensmitteln und Favoriten entfernt. Erfasste Verzehre bleiben im Tagebuch.',
        'This removes it from your foods and favorites. Logged servings stay in the diary.',
      ),
      action: tr(context, 'Löschen', 'Delete'),
      destructive: true,
    );
    if (!accepted || !mounted) return;
    setState(() => _saving = true);
    final ok = await trackingAction(
      context,
      () => state.remove('foods', widget.food!['id'] as String),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  Widget _group(String title, Iterable<Nutrient> items) {
    return TrackingPanel(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        title: Text(title),
        maintainState: true,
        childrenPadding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
        children: [
          for (final nutrient in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _nutrientField(nutrient),
            ),
        ],
      ),
    );
  }

  Widget _nutrientField(Nutrient nutrient) => TrackingNumberField(
    controller: _values[nutrient.key]!,
    label: nutrientLabel(context, nutrient),
    unit: nutrient.unit,
    optional: true,
    allowZero: true,
  );

  @override
  Widget build(BuildContext context) {
    return TrackingEditor(
      title: widget.food == null
          ? tr(context, 'Eigenes Lebensmittel', 'Custom food')
          : tr(context, 'Lebensmittel bearbeiten', 'Edit food'),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      onDelete: widget.food == null ? null : _delete,
      children: [
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: tr(context, 'Name', 'Name')),
          maxLength: 400,
          validator: (value) => (value ?? '').trim().isEmpty
              ? tr(context, 'Gib einen Namen ein.', 'Enter a name.')
              : null,
        ),
        TextFormField(
          controller: _brand,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: tr(context, 'Marke (optional)', 'Brand (optional)'),
          ),
          maxLength: 400,
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _basis,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(
              context,
              'Bezugsgröße für Nährwerte',
              'Nutrition basis',
            ),
          ),
          items: [
            for (final basis in ['g', 'ml'])
              DropdownMenuItem(
                value: basis,
                child: Text(tr(context, 'Pro 100 $basis', 'Per 100 $basis')),
              ),
          ],
          onChanged: (value) => setState(() => _basis = value!),
        ),
        const SizedBox(height: 12),
        TrackingNumberField(
          controller: _portion,
          label: tr(
            context,
            'Größe einer Portion (optional)',
            'Size of one serving (optional)',
          ),
          unit: _basis,
          optional: true,
        ),
        const SizedBox(height: 12),
        TrackingNumberField(
          controller: _density,
          label: tr(context, 'Dichte (optional)', 'Density (optional)'),
          unit: 'g/ml',
          optional: true,
        ),
        const SizedBox(height: 8),
        Text(
          tr(
            context,
            'Mit der Dichte kannst du Gramm in Milliliter umrechnen.',
            'Density lets you convert between grams and millilitres.',
          ),
        ),
        const SizedBox(height: 16),
        TrackingSection(
          tr(context, 'Nährwerte pro 100 $_basis', 'Nutrition per 100 $_basis'),
        ),
        Text(
          tr(
            context,
            'Lass unbekannte Werte leer.',
            'Leave unknown values blank.',
          ),
        ),
        const SizedBox(height: 12),
        for (final nutrient in nutrients.take(4))
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _nutrientField(nutrient),
          ),
        const SizedBox(height: 5),
        _group(
          tr(context, 'Weitere Nährstoffe', 'Other nutrients'),
          nutrients.skip(4).take(6),
        ),
        const SizedBox(height: 8),
        _group(
          tr(context, 'Vitamine', 'Vitamins'),
          nutrients.skip(10).take(13),
        ),
        const SizedBox(height: 8),
        _group(tr(context, 'Mineralstoffe', 'Minerals'), nutrients.skip(23)),
      ],
    );
  }
}

Future<void> openIntakeEditor(
  BuildContext context, {
  required Json food,
  required String date,
  required Future<Json?> Function(BuildContext context) chooseFood,
  Json? original,
  Json? template,
  String? meal,
}) {
  return openTrackingPage(
    context,
    _IntakeEditor(
      food: food,
      date: date,
      chooseFood: chooseFood,
      original: original,
      template: template,
      meal: meal,
    ),
  );
}

class _IntakeEditor extends StatefulWidget {
  const _IntakeEditor({
    required this.food,
    required this.date,
    required this.chooseFood,
    this.original,
    this.template,
    this.meal,
  });

  final Json food;
  final String date;
  final Future<Json?> Function(BuildContext context) chooseFood;
  final Json? original;
  final Json? template;
  final String? meal;

  @override
  State<_IntakeEditor> createState() => _IntakeEditorState();
}

class _IntakeEditorState extends State<_IntakeEditor> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _portion = TextEditingController();
  final _density = TextEditingController();
  Json? get _seed => widget.original ?? widget.template;
  late Json _food = widget.food;
  late String _unit = _seed?['unit'] as String? ?? _food['basis'] as String;
  late String _meal =
      widget.meal ?? _seed?['meal'] as String? ?? _mealForCurrentHour();
  late String _date = widget.date;
  late String? _time = widget.original == null
      ? trackingTimeNow()
      : widget.original!['time'] as String?;
  bool _initialized = false;
  bool _saving = false;

  static String _mealForCurrentHour() {
    final hour = DateTime.now().hour;
    if (hour < 10) return 'breakfast';
    if (hour < 14) return 'lunch';
    if (hour < 17) return 'snack';
    return 'dinner';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _amount.text = numberInput(context, _seed?['amount'] as num? ?? 100);
    _fillConversions();
  }

  void _fillConversions() {
    _portion.text = numberInput(context, _food['portionAmount'] as num?);
    _density.text = numberInput(context, _food['density'] as num?);
  }

  Json get _foodForEntry => {
    ..._food,
    if (parseInput(_portion.text) case final double portion when portion > 0)
      'portionAmount': portion,
    if (parseInput(_density.text) case final double density when density > 0)
      'density': density,
  };

  @override
  void dispose() {
    _amount.dispose();
    _portion.dispose();
    _density.dispose();
    super.dispose();
  }

  Future<void> _changeFood() async {
    final selected = await widget.chooseFood(context);
    if (selected == null || !mounted) return;
    setState(() {
      _food = selected;
      _unit = selected['basis'] as String;
      _fillConversions();
    });
  }

  Json _record(double amount) => {
    'id': widget.original?['id'] ?? newId(),
    'food': _foodForEntry,
    'amount': amount,
    'unit': _unit,
    'date': _date,
    if (_time != null) 'time': _time,
    'meal': _meal,
  };

  Future<void> _save() async {
    if (_form.currentState?.validate() != true) return;
    final state = AppState.of(context);
    await _run(() => state.put('entries', _record(parseInput(_amount.text)!)));
  }

  Future<void> _delete() async {
    final state = AppState.of(context);
    if (!await confirmTrackingDelete(context) || !mounted) return;
    await _run(() => state.remove('entries', widget.original!['id'] as String));
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _saving = true);
    final ok = await trackingAction(context, action);
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop();
  }

  void _selectUnit(String next) {
    final basis = _food['basis'] as String;
    if (_seed == null &&
        _amount.text == '100' &&
        _unit == basis &&
        next == 'portion') {
      _amount.text = '1';
    }
    setState(() => _unit = next);
  }

  @override
  Widget build(BuildContext context) {
    final basis = _food['basis'] as String;
    final amount = parseInput(_amount.text);
    final convertedFood = _foodForEntry;
    final needsPortion = _unit == 'portion' && _food['portionAmount'] == null;
    final needsDensity =
        _unit != 'portion' && _unit != basis && _food['density'] == null;
    final calculation = <String, dynamic>{
      'food': convertedFood,
      'amount': amount,
      'unit': _unit,
    };
    final values =
        amount != null &&
            amount > 0 &&
            supportedFoodUnits(convertedFood).contains(_unit)
        ? entryNutrients(calculation)
        : <String, dynamic>{};

    return TrackingEditor(
      title: widget.original == null
          ? tr(context, 'Verzehr erfassen', 'Log food')
          : tr(context, 'Verzehr bearbeiten', 'Edit food entry'),
      formKey: _form,
      saving: _saving,
      onSave: _save,
      onDelete: widget.original == null ? null : _delete,
      children: [
        TrackingPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _food['name'] as String,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_food['brand'] case final String brand) Text(brand),
              if (_food['source'] == 'off') const Text('Open Food Facts'),
              if (widget.original != null)
                TextButton(
                  onPressed: _saving ? null : _changeFood,
                  child: Text(
                    tr(context, 'Lebensmittel ändern', 'Change food'),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        TrackingNumberField(
          controller: _amount,
          label: tr(context, 'Menge', 'Amount'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: ValueKey('unit-$_unit'),
          initialValue: _unit,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'Einheit', 'Unit'),
          ),
          items: [
            for (final unit in ['g', 'ml', 'portion'])
              DropdownMenuItem(
                value: unit,
                child: Text(unitLabel(context, unit)),
              ),
          ],
          onChanged: (unit) => _selectUnit(unit!),
        ),
        if (needsPortion) ...[
          const SizedBox(height: 12),
          TrackingNumberField(
            controller: _portion,
            label: tr(context, 'Größe einer Portion', 'Size of one serving'),
            unit: basis,
            onChanged: (_) => setState(() {}),
          ),
        ],
        if (needsDensity) ...[
          const SizedBox(height: 12),
          TrackingNumberField(
            controller: _density,
            label: tr(
              context,
              'Dichte für die Umrechnung',
              'Density for the conversion',
            ),
            unit: 'g/ml',
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _meal,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr(context, 'Mahlzeit', 'Meal'),
          ),
          items: [
            for (final meal in mealKeys)
              DropdownMenuItem(
                value: meal,
                child: Text(mealLabel(context, meal)),
              ),
          ],
          onChanged: (meal) => setState(() => _meal = meal!),
        ),
        const SizedBox(height: 12),
        TrackingDateTimeFields(
          date: _date,
          onDate: (date) => setState(() => _date = date),
          time: _time,
          onTime: (time) => setState(() => _time = time),
        ),
        const SizedBox(height: 14),
        TrackingPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, 'Für diese Menge', 'For this amount'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              NutrientValues(values, items: nutrients.take(4)),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(tr(context, 'Alle Nährwerte', 'All nutrients')),
                children: [NutrientValues(values, items: nutrients.skip(4))],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TrackingPanel(
          padding: EdgeInsets.zero,
          child: ExpansionTile(
            title: Text(
              tr(
                context,
                'Lebensmittelwerte pro 100 $basis',
                'Food nutrition per 100 $basis',
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              if (_food['portionAmount'] case final num portion)
                Text(
                  tr(
                    context,
                    '1 Portion = ${localizedNumber(context, portion)} $basis',
                    '1 serving = ${localizedNumber(context, portion)} $basis',
                  ),
                ),
              if (_food['barcode'] case final String barcode)
                Text(tr(context, 'Barcode $barcode', 'Barcode $barcode')),
              NutrientValues(_food['nutrients'] as Json),
              Text(tr(context, '— · Ohne Angabe', '— · No data')),
            ],
          ),
        ),
      ],
    );
  }
}
