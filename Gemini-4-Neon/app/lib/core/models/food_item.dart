import 'nutrients.dart';

enum FoodSource {
  custom('custom'),
  openFoodFacts('open_food_facts');

  const FoodSource(this.jsonValue);
  final String jsonValue;

  static FoodSource fromJson(String? value) {
    for (final s in values) {
      if (s.jsonValue == value) return s;
    }
    return FoodSource.custom;
  }
}

enum BaseUnit {
  g('g'),
  ml('ml');

  const BaseUnit(this.jsonValue);
  final String jsonValue;

  static BaseUnit fromJson(String? value) {
    if (value?.toLowerCase() == 'ml') return BaseUnit.ml;
    return BaseUnit.g;
  }
}

/// Represents a food item (either user-created custom food or imported from
/// Open Food Facts) with full 31-nutrient data per 100 g or 100 ml.
class FoodItem {
  const FoodItem({
    required this.id,
    required this.name,
    this.nameDe,
    this.nameEn,
    this.brand,
    this.barcode,
    required this.source,
    required this.baseUnit,
    this.servingSize,
    this.servingUnit,
    this.servingLabel,
    this.densityGPerMl = 1.0,
    required this.nutrientsPer100,
    this.isFavorite = false,
    this.imageUrl,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      throw const FormatException('FoodItem.name must not be empty');
    }
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('FoodItem.id must not be empty');
    }
    final baseUnit = BaseUnit.fromJson(json['base_unit'] as String?);
    final rawServingSize = json['serving_size'];
    final servingSize = rawServingSize is num && rawServingSize > 0
        ? rawServingSize.toDouble()
        : null;
    final rawDensity = json['density_g_per_ml'];
    final density =
        rawDensity is num && rawDensity > 0 ? rawDensity.toDouble() : 1.0;

    return FoodItem(
      id: id,
      name: name,
      nameDe: (json['name_de'] as String?)?.trim(),
      nameEn: (json['name_en'] as String?)?.trim(),
      brand: (json['brand'] as String?)?.trim(),
      barcode: (json['barcode'] as String?)?.trim(),
      source: FoodSource.fromJson(json['source'] as String?),
      baseUnit: baseUnit,
      servingSize: servingSize,
      servingUnit: json['serving_unit'] != null
          ? BaseUnit.fromJson(json['serving_unit'] as String?)
          : null,
      servingLabel: (json['serving_label'] as String?)?.trim(),
      densityGPerMl: density,
      nutrientsPer100: NutrientProfile.fromJson(
        json['nutrients_per_100'] as Map<String, dynamic>?,
      ),
      isFavorite: json['is_favorite'] == true,
      imageUrl: (json['image_url'] as String?)?.trim(),
      createdAt: (json['created_at'] as String?) ?? '',
      updatedAt: (json['updated_at'] as String?) ?? '',
    );
  }

  final String id;
  final String name;
  final String? nameDe;
  final String? nameEn;
  final String? brand;
  final String? barcode;
  final FoodSource source;
  final BaseUnit baseUnit;
  final double? servingSize;
  final BaseUnit? servingUnit;
  final String? servingLabel;
  final double densityGPerMl;
  final NutrientProfile nutrientsPer100;
  final bool isFavorite;
  final String? imageUrl;
  final String createdAt;
  final String updatedAt;

  String displayNameForLocale(String languageCode) {
    if (languageCode == 'de' && nameDe != null && nameDe!.isNotEmpty) {
      return nameDe!;
    }
    if (languageCode == 'en' && nameEn != null && nameEn!.isNotEmpty) {
      return nameEn!;
    }
    return name;
  }

  double get effectiveServingSize => servingSize ?? 100.0;
  BaseUnit get effectiveServingUnit => servingUnit ?? baseUnit;

  /// Converts a logged quantity in `g`, `ml`, or `serving` into base units
  /// (grams if [baseUnit] is `g`, milliliters if [baseUnit] is `ml`).
  double toBaseAmount(double amount, AmountUnit unit) {
    if (amount <= 0 || !amount.isFinite) return 0.0;
    final density = densityGPerMl > 0 ? densityGPerMl : 1.0;
    switch (unit) {
      case AmountUnit.g:
        return baseUnit == BaseUnit.g ? amount : amount / density;
      case AmountUnit.ml:
        return baseUnit == BaseUnit.ml ? amount : amount * density;
      case AmountUnit.serving:
        final sSize = effectiveServingSize;
        final sUnit = effectiveServingUnit;
        final totalServingQty = amount * sSize;
        if (sUnit == baseUnit) return totalServingQty;
        return baseUnit == BaseUnit.g
            ? totalServingQty * density
            : totalServingQty / density;
    }
  }

  NutrientProfile computeNutrients(double amount, AmountUnit unit) {
    final baseAmount = toBaseAmount(amount, unit);
    return nutrientsPer100.scale(baseAmount / 100.0);
  }

  FoodItem copyWith({
    String? id,
    String? name,
    String? nameDe,
    String? nameEn,
    String? brand,
    String? barcode,
    FoodSource? source,
    BaseUnit? baseUnit,
    double? servingSize,
    bool clearServingSize = false,
    BaseUnit? servingUnit,
    String? servingLabel,
    bool clearServingLabel = false,
    double? densityGPerMl,
    NutrientProfile? nutrientsPer100,
    bool? isFavorite,
    String? imageUrl,
    String? createdAt,
    String? updatedAt,
  }) {
    return FoodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      nameDe: nameDe ?? this.nameDe,
      nameEn: nameEn ?? this.nameEn,
      brand: brand ?? this.brand,
      barcode: barcode ?? this.barcode,
      source: source ?? this.source,
      baseUnit: baseUnit ?? this.baseUnit,
      servingSize: clearServingSize ? null : (servingSize ?? this.servingSize),
      servingUnit: servingUnit ?? this.servingUnit,
      servingLabel:
          clearServingLabel ? null : (servingLabel ?? this.servingLabel),
      densityGPerMl: densityGPerMl ?? this.densityGPerMl,
      nutrientsPer100: nutrientsPer100 ?? this.nutrientsPer100,
      isFavorite: isFavorite ?? this.isFavorite,
      imageUrl: imageUrl ?? this.imageUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (nameDe != null && nameDe!.isNotEmpty) 'name_de': nameDe,
      if (nameEn != null && nameEn!.isNotEmpty) 'name_en': nameEn,
      if (brand != null && brand!.isNotEmpty) 'brand': brand,
      if (barcode != null && barcode!.isNotEmpty) 'barcode': barcode,
      'source': source.jsonValue,
      'base_unit': baseUnit.jsonValue,
      if (servingSize != null) 'serving_size': servingSize,
      if (servingUnit != null) 'serving_unit': servingUnit!.jsonValue,
      if (servingLabel != null && servingLabel!.isNotEmpty)
        'serving_label': servingLabel,
      if (densityGPerMl != 1.0) 'density_g_per_ml': densityGPerMl,
      'nutrients_per_100': nutrientsPer100.toJson(),
      'is_favorite': isFavorite,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'image_url': imageUrl,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

enum AmountUnit {
  g('g'),
  ml('ml'),
  serving('serving');

  const AmountUnit(this.jsonValue);
  final String jsonValue;

  static AmountUnit fromJson(String? value) {
    switch (value?.toLowerCase()) {
      case 'ml':
        return AmountUnit.ml;
      case 'serving':
      case 'portion':
        return AmountUnit.serving;
      default:
        return AmountUnit.g;
    }
  }
}
