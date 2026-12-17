/// Lebensmittel: eigene Einträge und aus Open Food Facts übernommene Produkte.
library;

import '../util/json.dart';
import 'nutrients.dart';
import 'record.dart';

enum FoodSource {
  off('off'),
  custom('custom');

  const FoodSource(this.key);

  final String key;
}

/// Ein Lebensmittel mit Nährwerten je Bezugsgröße.
///
/// Bezugsgrößen sind 100 g, 100 ml und eine Portion. Welche vorhanden sind,
/// hängt von der Quelle ab: Open Food Facts liefert häufig nur eine davon,
/// eigene Lebensmittel können beliebig ausgefüllt werden.
class FoodItem implements Record {
  const FoodItem({
    required this.id,
    required this.name,
    this.names = const <String, String>{},
    this.brand,
    this.barcode,
    this.source = FoodSource.custom,
    this.per100g,
    this.per100ml,
    this.perPortion,
    this.portionGrams,
    this.portionMilliliters,
    this.portionLabel,
    this.isFavorite = false,
    this.valueNotes = const <String>[],
    this.note,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FoodItem.fromJson(Map<String, Object?> json) {
    final id = requireString(json, 'id', maxLength: 80);
    final name = requireString(json, 'name', maxLength: 300);
    final names = <String, String>{};
    final rawNames = readMap(json['names']);
    if (rawNames != null) {
      for (final entry in rawNames.entries) {
        final value = readString(entry.value)?.trim();
        if (value != null && value.isNotEmpty) names[entry.key] = value;
      }
    }
    final source = requireEnum(json, 'source', FoodSource.values, (e) => e.key);
    final barcode = optionalString(json, 'barcode', maxLength: 40);
    final portionGrams = optionalNonNegative(json, 'portion_grams');
    final portionMilliliters = optionalNonNegative(json, 'portion_ml');
    final notes = <String>[];
    for (final value in readList(json['value_notes']) ?? const <Object?>[]) {
      final text = readString(value)?.trim();
      if (text != null && text.isNotEmpty) notes.add(text);
    }
    return FoodItem(
      id: id,
      name: name,
      names: names,
      brand: optionalString(json, 'brand', maxLength: 300),
      barcode: barcode,
      source: source,
      per100g: _optionalNutrients(json['per_100g']),
      per100ml: _optionalNutrients(json['per_100ml']),
      perPortion: _optionalNutrients(json['per_portion']),
      portionGrams: portionGrams,
      portionMilliliters: portionMilliliters,
      portionLabel: optionalString(json, 'portion_label', maxLength: 200),
      isFavorite: readBool(json['is_favorite']) ?? false,
      valueNotes: notes,
      note: optionalString(json, 'note'),
      createdAt: RecordTimestamps.readCreated(json),
      updatedAt: RecordTimestamps.readUpdated(json),
    );
  }

  @override
  final String id;

  /// Anzeigename (Standardsprache des Eintrags).
  final String name;

  /// Sprachvarianten des Namens, z. B. `{"de": "Haferflocken"}`.
  final Map<String, String> names;

  final String? brand;

  /// Barcode (EAN/UPC), falls vorhanden.
  final String? barcode;

  final FoodSource source;

  /// Nährwerte je 100 g.
  final NutrientMap? per100g;

  /// Nährwerte je 100 ml.
  final NutrientMap? per100ml;

  /// Nährwerte je Portion.
  final NutrientMap? perPortion;

  final double? portionGrams;

  final double? portionMilliliters;

  /// Bezeichnung der Portion, z. B. „1 Glas (250 ml)“.
  final String? portionLabel;

  final bool isFavorite;

  /// Codes für Hinweise zur Datenherkunft (siehe README).
  final List<String> valueNotes;

  final String? note;

  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  RecordKind get kind => RecordKind.food;

  bool get isCustom => source == FoodSource.custom;

  /// `true`, wenn mindestens eine Bezugsgröße Nährwerte enthält.
  bool get hasNutrientData =>
      (per100g?.isNotEmpty ?? false) ||
      (per100ml?.isNotEmpty ?? false) ||
      (perPortion?.isNotEmpty ?? false);

  /// Name in der gewünschten Sprache mit Rückfall auf [name].
  String nameFor(String locale) {
    final localized = names[locale];
    if (localized != null && localized.isNotEmpty) return localized;
    return name;
  }

  /// Kurzbeschreibung für Listen.
  String get displayTitle => brand == null || brand!.isEmpty ? name : '$name · $brand';

  /// Die Bezugsgröße, die in Listen angezeigt wird.
  NutrientMap? get primaryBasis {
    if (per100g != null && per100g!.isNotEmpty) return per100g;
    if (per100ml != null && per100ml!.isNotEmpty) return per100ml;
    if (perPortion != null && perPortion!.isNotEmpty) return perPortion;
    return per100g ?? per100ml ?? perPortion;
  }

  /// Einheit der primären Bezugsgröße („100 g“, „100 ml“, „Portion“).
  String get primaryBasisLabel {
    if (per100g != null && per100g!.isNotEmpty) return '100 g';
    if (per100ml != null && per100ml!.isNotEmpty) return '100 ml';
    if (perPortion != null && perPortion!.isNotEmpty) return 'portion';
    return '100 g';
  }

  FoodItem copyWith({
    String? id,
    String? name,
    Map<String, String>? names,
    String? brand,
    bool clearBrand = false,
    String? barcode,
    bool clearBarcode = false,
    FoodSource? source,
    NutrientMap? per100g,
    bool clearPer100g = false,
    NutrientMap? per100ml,
    bool clearPer100ml = false,
    NutrientMap? perPortion,
    bool clearPerPortion = false,
    double? portionGrams,
    bool clearPortionGrams = false,
    double? portionMilliliters,
    bool clearPortionMilliliters = false,
    String? portionLabel,
    bool clearPortionLabel = false,
    bool? isFavorite,
    List<String>? valueNotes,
    String? note,
    bool clearNote = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      names: names ?? this.names,
      brand: clearBrand ? null : (brand ?? this.brand),
      barcode: clearBarcode ? null : (barcode ?? this.barcode),
      source: source ?? this.source,
      per100g: clearPer100g ? null : (per100g ?? this.per100g),
      per100ml: clearPer100ml ? null : (per100ml ?? this.per100ml),
      perPortion: clearPerPortion ? null : (perPortion ?? this.perPortion),
      portionGrams: clearPortionGrams ? null : (portionGrams ?? this.portionGrams),
      portionMilliliters:
          clearPortionMilliliters ? null : (portionMilliliters ?? this.portionMilliliters),
      portionLabel: clearPortionLabel ? null : (portionLabel ?? this.portionLabel),
      isFavorite: isFavorite ?? this.isFavorite,
      valueNotes: valueNotes ?? this.valueNotes,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Object?> toJson() => <String, Object?>{
        'id': id,
        'name': name,
        if (names.isNotEmpty) 'names': names,
        if (brand != null) 'brand': brand,
        if (barcode != null) 'barcode': barcode,
        'source': source.key,
        if (per100g != null) 'per_100g': per100g!.toJson(),
        if (per100ml != null) 'per_100ml': per100ml!.toJson(),
        if (perPortion != null) 'per_portion': perPortion!.toJson(),
        if (portionGrams != null) 'portion_grams': portionGrams,
        if (portionMilliliters != null) 'portion_ml': portionMilliliters,
        if (portionLabel != null) 'portion_label': portionLabel,
        'is_favorite': isFavorite,
        if (valueNotes.isNotEmpty) 'value_notes': valueNotes,
        if (note != null) 'note': note,
        ...RecordTimestamps.write(createdAt, updatedAt),
      };

  static NutrientMap? _optionalNutrients(Object? json) {
    if (json == null) return null;
    final map = NutrientMapX.fromJson(json);
    return map.isEmpty ? null : map;
  }
}
