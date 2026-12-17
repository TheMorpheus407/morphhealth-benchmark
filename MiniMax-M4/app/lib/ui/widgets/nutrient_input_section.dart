import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../format.dart';
import '../labels.dart';
import 'form_fields.dart';

/// Eingabefelder für die Nährwerte einer Bezugsgröße.
class BasisInput {
  BasisInput(this.basis);

  final OffBasis basis;
  final Map<Nutrient, TextEditingController> controllers =
      <Nutrient, TextEditingController>{};
  bool enabled = false;
  bool _initialized = false;

  /// Legt die Felder an. [values] füllt vorhandene Werte ein.
  void ensureInitialized(NutrientMap? values) {
    if (_initialized) return;
    _initialized = true;
    for (final nutrient in Nutrient.values) {
      final value = values?[nutrient];
      controllers[nutrient] = TextEditingController(
        text: value == null ? '' : decimalInput(value),
      );
    }
  }

  /// Liest die eingegebenen Werte. Leere Felder bedeuten „unbekannt“.
  NutrientMap read() {
    final result = <Nutrient, double>{};
    for (final entry in controllers.entries) {
      final value = parseDecimal(entry.value.text);
      if (value != null && value >= 0) {
        result[entry.key] = value;
      }
    }
    return result;
  }

  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    controllers.clear();
  }
}

/// Eingabebereich für alle 31 Nährstoffe einer Bezugsgröße.
class NutrientInputSection extends StatelessWidget {
  const NutrientInputSection({
    super.key,
    required this.input,
    required this.enabled,
  });

  final BasisInput input;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!enabled) {
      return const SizedBox.shrink();
    }
    final children = <Widget>[];
    for (final group in NutrientGroup.values) {
      children.add(FormSectionTitle(Labels.nutrientGroup(l10n, group)));
      for (final nutrient in Nutrient.ofGroup(group)) {
        children.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: Text(Labels.nutrient(l10n, nutrient)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: input.controllers[nutrient],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      suffixText: nutrient.unit,
                      isDense: true,
                      hintText: l10n.nutritionUnknown,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
