/// Umwandlung von Open-Food-Facts-Antworten in Lebensmittelentwürfe.
///
/// Open Food Facts liefert Nährwerte in zwei Formen, die beide vorkommen:
///
/// 1. **flach** – `nutriments` mit Schlüsseln wie `proteins_100g`,
///    `proteins_100ml`, `proteins_serving` und `proteins_unit`.
/// 2. **strukturiert** – `nutrition.aggregated_set.nutrients` mit Einträgen
///    `{unit, value, value_computed, source_per, modifier}`.
///
/// Beide Formen werden hier auf die drei Bezugsgrößen 100 g, 100 ml und
/// Portion abgebildet. Alle Werte werden in kanonische Einheiten umgerechnet.
library;

import '../model/nutrients.dart';
import '../util/json.dart';
import 'off_nutrients.dart';

/// Bezugsgröße, in der ein Nährwert angegeben ist.
enum OffBasis {
  per100g('100g'),
  per100ml('100ml'),
  perServing('serving');

  const OffBasis(this.key);

  final String key;

  static OffBasis? fromKey(String? key) {
    if (key == null) return null;
    final normalized = key.trim().toLowerCase();
    for (final basis in OffBasis.values) {
      if (basis.key == normalized) return basis;
    }
    if (normalized == '100 g') return OffBasis.per100g;
    if (normalized == '100 ml') return OffBasis.per100ml;
    return null;
  }
}

/// Entwurf eines Lebensmittels aus einer Open-Food-Facts-Antwort.
class OffProductDraft {
  const OffProductDraft({
    required this.barcode,
    required this.name,
    required this.names,
    this.brand,
    this.per100g,
    this.per100ml,
    this.perPortion,
    this.portionGrams,
    this.portionMilliliters,
    this.portionLabel,
    this.valueNotes = const <String>[],
    required this.stats,
  });

  final String? barcode;
  final String name;
  final Map<String, String> names;
  final String? brand;
  final NutrientMap? per100g;
  final NutrientMap? per100ml;
  final NutrientMap? perPortion;
  final double? portionGrams;
  final double? portionMilliliters;
  final String? portionLabel;
  final List<String> valueNotes;

  /// Kennzahlen der Umwandlung (für `food.lookup` und die Anzeige).
  final Map<String, Object?> stats;

  /// Anzahl der gefundenen Nährstoffe über alle Bezugsgrößen.
  int get nutrientCount {
    final all = <Nutrient>{
      ...?per100g?.keys,
      ...?per100ml?.keys,
      ...?perPortion?.keys,
    };
    return all.length;
  }

  bool get hasNutrients => nutrientCount > 0;

  /// Name in der gewünschten Sprache mit Rückfall auf [name].
  String nameForLocale(String locale) => names[locale] ?? name;
}

class OffNormalizer {
  const OffNormalizer._();

  /// Wandelt ein Produktobjekt um. Gibt `null` zurück, wenn weder Name noch
  /// Barcode brauchbar sind.
  static OffProductDraft? normalize(
    Map<String, Object?> product, {
    String locale = 'de',
  }) {
    final barcode = _cleanBarcode(readString(product['code']));
    final names = _readNames(product, locale);
    final name = names[locale] ?? names['de'] ?? names['en'] ?? names['other'];
    if (name == null || name.isEmpty) {
      return null;
    }

    final brand = _cleanText(readString(product['brands']));
    final notes = <String>{};
    final per100g = <Nutrient, double>{};
    final per100ml = <Nutrient, double>{};
    final perPortion = <Nutrient, double>{};
    var unknownUnits = 0;
    var implausible = 0;
    var estimated = false;
    var shape = 'none';

    final dataPer = OffBasis.fromKey(readString(product['nutrition_data_per']));
    final serving = _readServing(product);

    final structured = _readStructured(product);
    if (structured != null) {
      shape = 'structured';
      final aggPer = OffBasis.fromKey(structured.per);
      final preparation = structured.preparation;
      if (preparation == 'prepared') notes.add('prepared');
      for (final entry in structured.nutrients.entries) {
        final nutrient = _nutrientFor(entry.key);
        if (nutrient == null) continue;
        final raw = entry.value;
        final value = readOffNumber(raw['value']) ?? readOffNumber(raw['value_computed']);
        if (value == null) continue;
        if (raw['modifier'] == '~' || raw['source'] == 'estimate') estimated = true;
        final conversion = convertOffValue(
          value: value,
          unit: readString(raw['unit']),
          nutrient: nutrient,
        );
        if (!conversion.isOk) {
          if (conversion.status == OffValueStatus.unknownUnit) {
            unknownUnits++;
          } else {
            implausible++;
          }
          continue;
        }
        final sourcePer = OffBasis.fromKey(readString(raw['source_per'])) ?? aggPer ?? dataPer;
        switch (sourcePer) {
          case OffBasis.per100g:
            per100g[nutrient] = conversion.value;
          case OffBasis.per100ml:
            per100ml[nutrient] = conversion.value;
          case OffBasis.perServing:
            perPortion[nutrient] = conversion.value;
            notes.add('serving_values');
          case null:
            per100g[nutrient] = conversion.value;
            notes.add('basis_assumed_100g');
        }
      }
    }

    final flat = _readFlat(product);
    if (flat != null && flat.isNotEmpty) {
      // Die flache Form ergänzt fehlende Werte; strukturierte Werte haben Vorrang.
      final flatResult = _normalizeFlat(
        flat: flat,
        dataPer: dataPer,
        serving: serving,
      );
      shape = shape == 'none' ? 'flat' : 'flat+structured';
      unknownUnits += flatResult.unknownUnits;
      implausible += flatResult.implausible;
      for (final entry in flatResult.per100g.entries) {
        per100g.putIfAbsent(entry.key, () => entry.value);
      }
      for (final entry in flatResult.per100ml.entries) {
        per100ml.putIfAbsent(entry.key, () => entry.value);
      }
      for (final entry in flatResult.perPortion.entries) {
        perPortion.putIfAbsent(entry.key, () => entry.value);
      }
      notes.addAll(flatResult.notes);
    }

    // Portion aus der Portionsgröße ableiten.
    double? portionGrams;
    double? portionMilliliters;
    String? portionLabel;
    if (serving != null && serving.quantity > 0) {
      portionGrams = serving.unit == 'g' ? serving.quantity : null;
      portionMilliliters = serving.unit == 'ml' ? serving.quantity : null;
      portionLabel = serving.label;
      if (perPortion.isEmpty) {
        final derived = _derivePortion(
          quantity: serving.quantity,
          unit: serving.unit,
          per100g: per100g,
          per100ml: per100ml,
        );
        if (derived != null) {
          perPortion.addAll(derived.values);
          notes.addAll(derived.notes);
        }
      }
    }

    if (per100g.isEmpty && per100ml.isNotEmpty) notes.add('per_100ml');
    if (estimated) notes.add('partly_estimated');

    return OffProductDraft(
      barcode: barcode,
      name: name,
      names: names,
      brand: brand,
      per100g: per100g.isEmpty ? null : per100g,
      per100ml: per100ml.isEmpty ? null : per100ml,
      perPortion: perPortion.isEmpty ? null : perPortion,
      portionGrams: portionGrams,
      portionMilliliters: portionMilliliters,
      portionLabel: portionLabel,
      valueNotes: notes.toList(growable: false)..sort(),
      stats: <String, Object?>{
        'shape': shape,
        'declared_basis': dataPer?.key,
        'nutrients_found': <String, Object?>{
          'per_100g': per100g.length,
          'per_100ml': per100ml.length,
          'per_portion': perPortion.length,
        },
        'skipped_unknown_unit': unknownUnits,
        'skipped_implausible': implausible,
        'partly_estimated': estimated,
      },
    );
  }

  // ------------------------------------------------------------- Namen

  static Map<String, String> _readNames(Map<String, Object?> product, String locale) {
    final result = <String, String>{};
    final base = _cleanText(readString(product['product_name']));
    final generic = _cleanText(readString(product['generic_name']));
    final lang = (readString(product['lang']) ?? readString(product['lc']) ?? '').toLowerCase();

    for (final code in const <String>['de', 'en']) {
      final localized = _cleanText(readString(product['product_name_$code']));
      final localizedGeneric = _cleanText(readString(product['generic_name_$code']));
      final candidate = localized ??
          (lang == code ? base : null) ??
          localizedGeneric ??
          (lang == code ? generic : null);
      if (candidate != null && candidate.isNotEmpty) result[code] = candidate;
    }
    if (base != null && base.isNotEmpty) {
      result.putIfAbsent('other', () => base);
    } else if (generic != null && generic.isNotEmpty) {
      result.putIfAbsent('other', () => generic);
    }
    // Fällt die gewünschte Sprache aus, wird die jeweils andere verwendet.
    if (!result.containsKey(locale)) {
      final fallback = result['de'] ?? result['en'] ?? result['other'];
      if (fallback != null) result[locale] = fallback;
    }
    return result;
  }

  // ----------------------------------------------------- Strukturierte Form

  static _Structured? _readStructured(Map<String, Object?> product) {
    final nutrition = readMap(product['nutrition']);
    if (nutrition == null) return null;
    final aggregated = readMap(nutrition['aggregated_set']);
    if (aggregated == null) return null;
    final nutrients = readMap(aggregated['nutrients']);
    if (nutrients == null) return null;
    final parsed = <String, Map<String, Object?>>{};
    for (final entry in nutrients.entries) {
      final value = readMap(entry.value);
      if (value != null) parsed[entry.key] = value;
    }
    return _Structured(
      nutrients: parsed,
      per: readString(aggregated['per']),
      preparation: readString(aggregated['preparation']),
    );
  }

  // ---------------------------------------------------------- Flache Form

  static Map<String, Object?>? _readFlat(Map<String, Object?> product) {
    final flat = readMap(product['nutriments']);
    if (flat != null && flat.isNotEmpty) return flat;
    final nutrition = readMap(product['nutrition']);
    if (nutrition != null && !nutrition.containsKey('aggregated_set')) {
      return nutrition;
    }
    return null;
  }

  static _FlatResult _normalizeFlat({
    required Map<String, Object?> flat,
    required OffBasis? dataPer,
    required _Serving? serving,
  }) {
    final per100g = <Nutrient, double>{};
    final per100ml = <Nutrient, double>{};
    final perPortion = <Nutrient, double>{};
    final notes = <String>{};
    var unknownUnits = 0;
    var implausible = 0;

    final candidates = <String>{
      for (final key in flat.keys)
        if (key.endsWith('_100g') || key.endsWith('_100ml') || key.endsWith('_serving'))
          key.substring(0, key.lastIndexOf('_')),
    }..removeWhere((key) => key.endsWith('_prepared'));

    for (final nutrient in Nutrient.values) {
      final id = pickSourceId(nutrient, candidates);
      if (id == null) continue;
      final unit = readString(flat['${id}_unit']);
      final v100 = readOffNumber(flat['${id}_100g']);
      final v100ml = readOffNumber(flat['${id}_100ml']);
      final vServing = readOffNumber(flat['${id}_serving']);

      if (v100ml != null) {
        final conversion = convertOffValue(value: v100ml, unit: unit, nutrient: nutrient);
        if (conversion.isOk) {
          per100ml[nutrient] = conversion.value;
        } else if (conversion.status == OffValueStatus.unknownUnit) {
          unknownUnits++;
        } else {
          implausible++;
        }
      }

      if (v100 != null) {
        final conversion = convertOffValue(value: v100, unit: unit, nutrient: nutrient);
        if (!conversion.isOk) {
          if (conversion.status == OffValueStatus.unknownUnit) {
            unknownUnits++;
          } else {
            implausible++;
          }
        } else if (dataPer == OffBasis.per100ml) {
          per100ml[nutrient] = conversion.value;
        } else if (dataPer == OffBasis.per100g) {
          per100g[nutrient] = conversion.value;
          // Getränke werden im Suchindex gelegentlich als „100 g“ deklariert,
          // obwohl die Werte je 100 ml gelten. Das lässt sich an der
          // Portionsangabe in Millilitern erkennen; die Quelle wird dann nicht
          // umgedeutet, aber der Hinweis wird gespeichert.
          if (serving != null &&
              serving.unit == 'ml' &&
              vServing != null &&
              serving.quantity > 0 &&
              _looksLikePer100(
                value100: v100,
                valueServing: vServing,
                servingQuantity: serving.quantity,
              )) {
            notes.add('basis_maybe_100ml');
          }
        } else {
          // Basis unbekannt oder „serving“: prüfen, ob das Feld „_100g“ wirklich
          // je 100 Einheiten gilt, indem der Portionswert gegengerechnet wird.
          final looksPer100 = _looksLikePer100(
            value100: v100,
            valueServing: vServing,
            servingQuantity: serving?.quantity ?? 0,
          );
          if (looksPer100) {
            if (serving?.unit == 'ml') {
              per100ml[nutrient] = conversion.value;
            } else {
              per100g[nutrient] = conversion.value;
            }
            if (dataPer == null) notes.add('basis_assumed_100g');
          } else {
            perPortion[nutrient] = conversion.value;
            notes.add('serving_values');
            if (serving != null && serving.quantity > 0) {
              final factor = 100 / serving.quantity;
              if (serving.unit == 'ml') {
                per100ml[nutrient] = roundNutrient(conversion.value * factor);
              } else if (serving.unit == 'g') {
                per100g[nutrient] = roundNutrient(conversion.value * factor);
              }
              notes.add('serving_converted');
            }
          }
        }
      }

      if (vServing != null && !perPortion.containsKey(nutrient)) {
        final conversion = convertOffValue(value: vServing, unit: unit, nutrient: nutrient);
        if (conversion.isOk) {
          perPortion[nutrient] = conversion.value;
        } else if (conversion.status == OffValueStatus.unknownUnit) {
          unknownUnits++;
        } else {
          implausible++;
        }
      }
    }

    return _FlatResult(
      per100g: per100g,
      per100ml: per100ml,
      perPortion: perPortion,
      notes: notes,
      unknownUnits: unknownUnits,
      implausible: implausible,
    );
  }

  /// `true`, wenn `value100` und `valueServing` im Verhältnis
  /// `servingQuantity / 100` stehen.
  static bool _looksLikePer100({
    required double value100,
    required double? valueServing,
    required double servingQuantity,
  }) {
    if (valueServing == null || servingQuantity <= 0) return true;
    if (valueServing == 0 && value100 == 0) return true;
    final expected = value100 * servingQuantity / 100;
    final tolerance = (expected.abs() * 0.06) + 0.05;
    return (expected - valueServing).abs() <= tolerance;
  }

  // ---------------------------------------------------------- Portionen

  static _Serving? _readServing(Map<String, Object?> product) {
    final label = _cleanText(readString(product['serving_size']));
    var quantity = readOffNumber(product['serving_quantity']) ?? 0;
    var unit = (readString(product['serving_quantity_unit']) ?? '').trim().toLowerCase();
    if (quantity <= 0 || (unit != 'g' && unit != 'ml')) {
      final parsed = _parseServingSize(label);
      if (parsed != null) {
        quantity = parsed.quantity;
        unit = parsed.unit;
      }
    }
    if (quantity <= 0) return null;
    if (unit == 'l') {
      quantity *= 1000;
      unit = 'ml';
    } else if (unit == 'kg') {
      quantity *= 1000;
      unit = 'g';
    }
    if (unit != 'g' && unit != 'ml') return null;
    return _Serving(quantity: quantity, unit: unit, label: label);
  }

  static _Serving? _parseServingSize(String? text) {
    if (text == null || text.isEmpty) return null;
    final match = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|mg|ml|l|cl)\b',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) return null;
    final value = double.tryParse(match.group(1)!.replaceAll(',', '.'));
    if (value == null || value <= 0) return null;
    var unit = match.group(2)!.toLowerCase();
    var quantity = value;
    if (unit == 'kg') {
      quantity *= 1000;
      unit = 'g';
    } else if (unit == 'mg') {
      quantity /= 1000;
      unit = 'g';
    } else if (unit == 'l') {
      quantity *= 1000;
      unit = 'ml';
    } else if (unit == 'cl') {
      quantity *= 10;
      unit = 'ml';
    }
    return _Serving(quantity: quantity, unit: unit, label: text);
  }

  static _DerivedPortion? _derivePortion({
    required double quantity,
    required String unit,
    required NutrientMap per100g,
    required NutrientMap per100ml,
  }) {
    final factor = quantity / 100;
    if (unit == 'g' && per100g.isNotEmpty) {
      return _DerivedPortion(per100g.scaled(factor), const <String>{});
    }
    if (unit == 'ml' && per100ml.isNotEmpty) {
      return _DerivedPortion(per100ml.scaled(factor), const <String>{});
    }
    if (unit == 'ml' && per100g.isNotEmpty) {
      return _DerivedPortion(per100g.scaled(factor), const <String>{'density_approx'});
    }
    if (unit == 'g' && per100ml.isNotEmpty) {
      return _DerivedPortion(per100ml.scaled(factor), const <String>{'density_approx'});
    }
    return null;
  }

  // ----------------------------------------------------------- Hilfen

  static Nutrient? _nutrientFor(String sourceId) {
    for (final entry in kOffNutrientIds.entries) {
      if (entry.value.contains(sourceId)) return entry.key;
    }
    return null;
  }

  static String? _cleanText(String? value) {
    if (value == null) return null;
    final collapsed = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    return collapsed.isEmpty ? null : collapsed;
  }

  static String? _cleanBarcode(String? value) {
    if (value == null) return null;
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : digits;
  }
}

class _Structured {
  const _Structured({
    required this.nutrients,
    required this.per,
    required this.preparation,
  });

  final Map<String, Map<String, Object?>> nutrients;
  final String? per;
  final String? preparation;
}

class _FlatResult {
  const _FlatResult({
    required this.per100g,
    required this.per100ml,
    required this.perPortion,
    required this.notes,
    required this.unknownUnits,
    required this.implausible,
  });

  final NutrientMap per100g;
  final NutrientMap per100ml;
  final NutrientMap perPortion;
  final Set<String> notes;
  final int unknownUnits;
  final int implausible;
}

class _Serving {
  const _Serving({
    required this.quantity,
    required this.unit,
    required this.label,
  });

  final double quantity;
  final String unit;
  final String? label;
}

class _DerivedPortion {
  const _DerivedPortion(this.values, this.notes);

  final NutrientMap values;
  final Set<String> notes;
}
