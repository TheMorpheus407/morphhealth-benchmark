import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../widgets/common.dart';
import '../widgets/form_fields.dart';
import '../widgets/nutrient_input_section.dart';

/// Eigenes Lebensmittel anlegen oder bearbeiten.
///
/// Für Produkte aus Open Food Facts wird der Bildschirm als „Kopie“
/// verwendet: die Werte sind vorausgefüllt, gespeichert wird ein neues
/// eigenes Lebensmittel.
class FoodEditorScreen extends StatefulWidget {
  const FoodEditorScreen({
    super.key,
    required this.controller,
    this.source,
  });

  final AppController controller;
  final FoodItem? source;

  @override
  State<FoodEditorScreen> createState() => _FoodEditorScreenState();
}

class _FoodEditorScreenState extends State<FoodEditorScreen> {
  late final TextEditingController _name;
  late final TextEditingController _brand;
  late final TextEditingController _barcode;
  late final TextEditingController _note;
  late final TextEditingController _portionGrams;
  late final TextEditingController _portionMilliliters;
  late final TextEditingController _portionLabel;
  late final Map<OffBasis, BasisInput> _inputs;
  late bool _favorite;
  String? _nameError;
  String? _basisError;

  bool get _isCopy =>
      widget.source != null && widget.source!.source == FoodSource.off;

  @override
  void initState() {
    super.initState();
    final source = widget.source;
    _name = TextEditingController(text: source?.name ?? '');
    _brand = TextEditingController(text: source?.brand ?? '');
    _barcode = TextEditingController(text: source?.barcode ?? '');
    _note = TextEditingController(text: source?.note ?? '');
    _portionGrams = TextEditingController(
      text: source?.portionGrams == null
          ? ''
          : decimalInput(source!.portionGrams!),
    );
    _portionMilliliters = TextEditingController(
      text: source?.portionMilliliters == null
          ? ''
          : decimalInput(source!.portionMilliliters!),
    );
    _portionLabel = TextEditingController(text: source?.portionLabel ?? '');
    _favorite = source?.isFavorite ?? false;
    _inputs = <OffBasis, BasisInput>{
      OffBasis.per100g: BasisInput(OffBasis.per100g),
      OffBasis.per100ml: BasisInput(OffBasis.per100ml),
      OffBasis.perServing: BasisInput(OffBasis.perServing),
    };
    if (source != null) {
      _setBasis(OffBasis.per100g, source.per100g);
      _setBasis(OffBasis.per100ml, source.per100ml);
      _setBasis(OffBasis.perServing, source.perPortion);
    } else {
      _setBasis(OffBasis.per100g, null);
    }
  }

  void _setBasis(OffBasis basis, NutrientMap? values) {
    final input = _inputs[basis]!;
    input.enabled = true;
    input.ensureInitialized(values);
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _barcode.dispose();
    _note.dispose();
    _portionGrams.dispose();
    _portionMilliliters.dispose();
    _portionLabel.dispose();
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  void _toggleBasis(OffBasis basis, bool enabled) {
    setState(() {
      final input = _inputs[basis]!;
      if (enabled) {
        _setBasis(basis, null);
      } else {
        input.enabled = false;
      }
      _basisError = null;
    });
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = l10n.foodNameRequired);
      return;
    }
    final enabled = _inputs.values.where((input) => input.enabled).toList();
    if (enabled.isEmpty) {
      setState(() => _basisError = l10n.foodNoBasisSelected);
      return;
    }
    setState(() {
      _nameError = null;
      _basisError = null;
    });
    final portionGrams = parseDecimal(_portionGrams.text);
    final portionMilliliters = parseDecimal(_portionMilliliters.text);
    final note = _note.text.trim();
    final brand = _brand.text.trim();
    final barcode = _barcode.text.trim();
    final portionLabel = _portionLabel.text.trim();
    final service = widget.controller.app.nutrition;
    final source = widget.source;
    final saved = await guardSave(
      context,
      () => service.saveCustomFood(
        id: _isCopy ? null : source?.id,
        name: name,
        brand: brand.isEmpty ? null : brand,
        barcode: barcode.isEmpty ? null : barcode,
        per100g: _inputs[OffBasis.per100g]!.enabled
            ? _inputs[OffBasis.per100g]!.read()
            : null,
        per100ml: _inputs[OffBasis.per100ml]!.enabled
            ? _inputs[OffBasis.per100ml]!.read()
            : null,
        perPortion: _inputs[OffBasis.perServing]!.enabled
            ? _inputs[OffBasis.perServing]!.read()
            : null,
        portionGrams: portionGrams,
        portionMilliliters: portionMilliliters,
        portionLabel: portionLabel.isEmpty ? null : portionLabel,
        isFavorite: _favorite,
        note: note.isEmpty ? null : note,
      ),
      successMessage: l10n.foodSaved,
    );
    if (saved && mounted) {
      Navigator.of(context).pop();
    }
  }

  String _basisLabel(AppLocalizations l10n, OffBasis basis) {
    switch (basis) {
      case OffBasis.per100g:
        return l10n.foodBasis100g;
      case OffBasis.per100ml:
        return l10n.foodBasis100ml;
      case OffBasis.perServing:
        return l10n.foodBasisPortion;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = widget.source == null;
    final portionEnabled = _inputs[OffBasis.perServing]!.enabled;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew
              ? l10n.foodEditorNew
              : (_isCopy ? l10n.foodCopyAsCustom : l10n.foodEditorEdit),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: isNew,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.foodName,
              errorText: _nameError,
            ),
            onChanged: (_) => setState(() => _nameError = null),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _brand,
            decoration: InputDecoration(labelText: l10n.foodBrand),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _barcode,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.foodBarcode),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _favorite,
            onChanged: (value) => setState(() => _favorite = value),
            title: Text(l10n.foodFavorite),
            contentPadding: EdgeInsets.zero,
          ),
          FormSectionTitle(l10n.foodBasis),
          Text(
            l10n.foodLeaveEmpty,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: OffBasis.values.map((basis) {
              final input = _inputs[basis]!;
              return FilterChip(
                label: Text(_basisLabel(l10n, basis)),
                selected: input.enabled,
                onSelected: (value) => _toggleBasis(basis, value),
              );
            }).toList(growable: false),
          ),
          if (_basisError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _basisError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          if (portionEnabled) ...<Widget>[
            const SizedBox(height: 12),
            TextField(
              controller: _portionGrams,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: l10n.foodPortionGrams),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portionMilliliters,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l10n.foodPortionMilliliters,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _portionLabel,
              decoration: InputDecoration(
                labelText: l10n.foodPortionLabel,
                hintText: l10n.foodPortionLabelHint,
              ),
            ),
          ],
          for (final basis in OffBasis.values) ...<Widget>[
            if (_inputs[basis]!.enabled) ...<Widget>[
              FormSectionTitle(
                l10n.foodNutrientValues(_basisLabel(l10n, basis)),
              ),
              NutrientInputSection(
                input: _inputs[basis]!,
                enabled: _inputs[basis]!.enabled,
              ),
            ],
          ],
          const SizedBox(height: 16),
          NoteField(controller: _note, label: l10n.commonNote),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.check),
            label: Text(l10n.commonSave),
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
