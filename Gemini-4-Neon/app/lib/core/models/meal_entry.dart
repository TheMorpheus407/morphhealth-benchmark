import 'food_item.dart';
import 'local_date.dart';
import 'nutrients.dart';

enum MealType {
  breakfast('breakfast'),
  lunch('lunch'),
  dinner('dinner'),
  snack('snack');

  const MealType(this.jsonValue);
  final String jsonValue;

  static MealType fromJson(String? value) {
    for (final t in values) {
      if (t.jsonValue == value?.toLowerCase()) return t;
    }
    throw FormatException('Invalid MealType: $value');
  }
}

/// Logged consumption entry (P03).
///
/// Stores an immutable snapshot of per-100 nutrients and serving metadata so
/// historical entries stay accurate even if a food item is edited or removed,
/// while supporting exact recalculation when amount or unit is edited.
class MealEntry {
  const MealEntry({
    required this.id,
    this.foodId,
    required this.foodName,
    this.brand,
    this.barcode,
    required this.source,
    required this.baseUnit,
    this.servingSize,
    this.servingUnit,
    this.servingLabel,
    this.densityGPerMl = 1.0,
    required this.nutrientsPer100,
    required this.amount,
    required this.unit,
    required this.mealType,
    required this.localDate,
    required this.timestamp,
    this.note,
  });

  factory MealEntry.fromFood({
    required String id,
    required FoodItem food,
    required double amount,
    required AmountUnit unit,
    required MealType mealType,
    required LocalDate localDate,
    required String timestamp,
    String? note,
  }) {
    return MealEntry(
      id: id,
      foodId: food.id,
      foodName: food.name,
      brand: food.brand,
      barcode: food.barcode,
      source: food.source,
      baseUnit: food.baseUnit,
      servingSize: food.servingSize,
      servingUnit: food.servingUnit,
      servingLabel: food.servingLabel,
      densityGPerMl: food.densityGPerMl,
      nutrientsPer100: food.nutrientsPer100,
      amount: amount,
      unit: unit,
      mealType: mealType,
      localDate: localDate,
      timestamp: timestamp,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
    );
  }

  factory MealEntry.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      throw const FormatException('MealEntry.id must not be empty');
    }
    final foodName = (json['food_name'] as String?)?.trim() ?? '';
    if (foodName.isEmpty) {
      throw const FormatException('MealEntry.food_name must not be empty');
    }
    final rawAmount = json['amount'];
    if (rawAmount is! num || !rawAmount.isFinite || rawAmount <= 0) {
      throw FormatException('MealEntry.amount must be positive: $rawAmount');
    }
    final localDate = LocalDate.parse(json['local_date'] as String);
    final timestamp = (json['timestamp'] as String?)?.trim() ?? '';
    if (timestamp.isEmpty) {
      throw const FormatException('MealEntry.timestamp must not be empty');
    }
    final baseUnit = BaseUnit.fromJson(json['base_unit'] as String?);
    final rawServingSize = json['serving_size'];
    final rawDensity = json['density_g_per_ml'];
    return MealEntry(
      id: id,
      foodId: (json['food_id'] as String?)?.trim(),
      foodName: foodName,
      brand: (json['brand'] as String?)?.trim(),
      barcode: (json['barcode'] as String?)?.trim(),
      source: FoodSource.fromJson(json['source'] as String?),
      baseUnit: baseUnit,
      servingSize: rawServingSize is num && rawServingSize > 0
          ? rawServingSize.toDouble()
          : null,
      servingUnit: json['serving_unit'] != null
          ? BaseUnit.fromJson(json['serving_unit'] as String?)
          : null,
      servingLabel: (json['serving_label'] as String?)?.trim(),
      densityGPerMl:
          rawDensity is num && rawDensity > 0 ? rawDensity.toDouble() : 1.0,
      nutrientsPer100: NutrientProfile.fromJson(
        json['nutrients_per_100'] as Map<String, dynamic>?,
      ),
      amount: rawAmount.toDouble(),
      unit: AmountUnit.fromJson(json['unit'] as String?),
      mealType: MealType.fromJson(json['meal_type'] as String?),
      localDate: localDate,
      timestamp: timestamp,
      note: (json['note'] as String?)?.trim(),
    );
  }

  final String id;
  final String? foodId;
  final String foodName;
  final String? brand;
  final String? barcode;
  final FoodSource source;
  final BaseUnit baseUnit;
  final double? servingSize;
  final BaseUnit? servingUnit;
  final String? servingLabel;
  final double densityGPerMl;
  final NutrientProfile nutrientsPer100;
  final double amount;
  final AmountUnit unit;
  final MealType mealType;
  final LocalDate localDate;
  final String timestamp;
  final String? note;

  double get effectiveBaseAmount {
    final density = densityGPerMl > 0 ? densityGPerMl : 1.0;
    switch (unit) {
      case AmountUnit.g:
        return baseUnit == BaseUnit.g ? amount : amount / density;
      case AmountUnit.ml:
        return baseUnit == BaseUnit.ml ? amount : amount * density;
      case AmountUnit.serving:
        final sSize = servingSize ?? 100.0;
        final sUnit = servingUnit ?? baseUnit;
        final total = amount * sSize;
        if (sUnit == baseUnit) return total;
        return baseUnit == BaseUnit.g ? total * density : total / density;
    }
  }

  NutrientProfile get computedNutrients =>
      nutrientsPer100.scale(effectiveBaseAmount / 100.0);

  FoodItem toSnapshotFoodItem() => FoodItem(
        id: foodId ?? 'snapshot_$id',
        name: foodName,
        brand: brand,
        barcode: barcode,
        source: source,
        baseUnit: baseUnit,
        servingSize: servingSize,
        servingUnit: servingUnit,
        servingLabel: servingLabel,
        densityGPerMl: densityGPerMl,
        nutrientsPer100: nutrientsPer100,
        createdAt: timestamp,
        updatedAt: timestamp,
      );

  MealEntry copyWith({
    String? id,
    String? foodId,
    String? foodName,
    String? brand,
    String? barcode,
    FoodSource? source,
    BaseUnit? baseUnit,
    double? servingSize,
    BaseUnit? servingUnit,
    String? servingLabel,
    double? densityGPerMl,
    NutrientProfile? nutrientsPer100,
    double? amount,
    AmountUnit? unit,
    MealType? mealType,
    LocalDate? localDate,
    String? timestamp,
    String? note,
    bool clearNote = false,
  }) {
    return MealEntry(
      id: id ?? this.id,
      foodId: foodId ?? this.foodId,
      foodName: foodName ?? this.foodName,
      brand: brand ?? this.brand,
      barcode: barcode ?? this.barcode,
      source: source ?? this.source,
      baseUnit: baseUnit ?? this.baseUnit,
      servingSize: servingSize ?? this.servingSize,
      servingUnit: servingUnit ?? this.servingUnit,
      servingLabel: servingLabel ?? this.servingLabel,
      densityGPerMl: densityGPerMl ?? this.densityGPerMl,
      nutrientsPer100: nutrientsPer100 ?? this.nutrientsPer100,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      mealType: mealType ?? this.mealType,
      localDate: localDate ?? this.localDate,
      timestamp: timestamp ?? this.timestamp,
      note: clearNote ? null : (note ?? this.note),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (foodId != null && foodId!.isNotEmpty) 'food_id': foodId,
      'food_name': foodName,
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
      'amount': amount,
      'unit': unit.jsonValue,
      'meal_type': mealType.jsonValue,
      'local_date': localDate.toIsoString(),
      'timestamp': timestamp,
      if (note != null && note!.isNotEmpty) 'note': note,
    };
  }
}
