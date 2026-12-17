/// Voluntary user-chosen daily goals for water, calories, and macronutrients (P02, P03).
/// Every goal is nullable — unset goals are simply not tracked or judged.
class NutritionGoals {
  const NutritionGoals({
    this.waterMl,
    this.caloriesKcal,
    this.proteinG,
    this.carbsG,
    this.fatG,
  });

  factory NutritionGoals.empty() => const NutritionGoals();

  factory NutritionGoals.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const NutritionGoals();
    return NutritionGoals(
      waterMl: _posInt(json['water_ml']),
      caloriesKcal: _posDouble(json['calories_kcal']),
      proteinG: _posDouble(json['protein_g']),
      carbsG: _posDouble(json['carbs_g']),
      fatG: _posDouble(json['fat_g']),
    );
  }

  static int? _posInt(dynamic v) =>
      v is num && v.isFinite && v > 0 ? v.round() : null;

  static double? _posDouble(dynamic v) =>
      v is num && v.isFinite && v > 0 ? v.toDouble() : null;

  final int? waterMl;
  final double? caloriesKcal;
  final double? proteinG;
  final double? carbsG;
  final double? fatG;

  bool get hasAnyGoal =>
      waterMl != null ||
      caloriesKcal != null ||
      proteinG != null ||
      carbsG != null ||
      fatG != null;

  Map<String, dynamic> toJson() => {
        if (waterMl != null) 'water_ml': waterMl,
        if (caloriesKcal != null) 'calories_kcal': caloriesKcal,
        if (proteinG != null) 'protein_g': proteinG,
        if (carbsG != null) 'carbs_g': carbsG,
        if (fatG != null) 'fat_g': fatG,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NutritionGoals &&
          waterMl == other.waterMl &&
          caloriesKcal == other.caloriesKcal &&
          proteinG == other.proteinG &&
          carbsG == other.carbsG &&
          fatG == other.fatG;

  @override
  int get hashCode =>
      Object.hash(waterMl, caloriesKcal, proteinG, carbsG, fatG);
}
