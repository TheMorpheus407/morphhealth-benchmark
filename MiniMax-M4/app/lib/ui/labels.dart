import 'package:morphhealth_core/morphhealth_core.dart';

import '../l10n/app_localizations.dart';

/// Anzeigenamen für Aufzählungen der Kernbibliothek.
abstract final class Labels {
  static String nutrient(AppLocalizations l10n, Nutrient nutrient) {
    switch (nutrient) {
      case Nutrient.energyKcal:
        return l10n.nutrient_energy_kcal;
      case Nutrient.protein:
        return l10n.nutrient_protein;
      case Nutrient.carbohydrates:
        return l10n.nutrient_carbohydrates;
      case Nutrient.fat:
        return l10n.nutrient_fat;
      case Nutrient.saturatedFat:
        return l10n.nutrient_saturated_fat;
      case Nutrient.sugar:
        return l10n.nutrient_sugar;
      case Nutrient.fiber:
        return l10n.nutrient_fiber;
      case Nutrient.salt:
        return l10n.nutrient_salt;
      case Nutrient.sodium:
        return l10n.nutrient_sodium;
      case Nutrient.caffeine:
        return l10n.nutrient_caffeine;
      case Nutrient.vitaminA:
        return l10n.nutrient_vitamin_a;
      case Nutrient.vitaminC:
        return l10n.nutrient_vitamin_c;
      case Nutrient.vitaminD:
        return l10n.nutrient_vitamin_d;
      case Nutrient.vitaminE:
        return l10n.nutrient_vitamin_e;
      case Nutrient.vitaminK:
        return l10n.nutrient_vitamin_k;
      case Nutrient.vitaminB1:
        return l10n.nutrient_vitamin_b1;
      case Nutrient.vitaminB2:
        return l10n.nutrient_vitamin_b2;
      case Nutrient.vitaminB3:
        return l10n.nutrient_vitamin_b3;
      case Nutrient.vitaminB5:
        return l10n.nutrient_vitamin_b5;
      case Nutrient.vitaminB6:
        return l10n.nutrient_vitamin_b6;
      case Nutrient.vitaminB7:
        return l10n.nutrient_vitamin_b7;
      case Nutrient.vitaminB9:
        return l10n.nutrient_vitamin_b9;
      case Nutrient.vitaminB12:
        return l10n.nutrient_vitamin_b12;
      case Nutrient.calcium:
        return l10n.nutrient_calcium;
      case Nutrient.iron:
        return l10n.nutrient_iron;
      case Nutrient.magnesium:
        return l10n.nutrient_magnesium;
      case Nutrient.potassium:
        return l10n.nutrient_potassium;
      case Nutrient.zinc:
        return l10n.nutrient_zinc;
      case Nutrient.selenium:
        return l10n.nutrient_selenium;
      case Nutrient.iodine:
        return l10n.nutrient_iodine;
      case Nutrient.phosphorus:
        return l10n.nutrient_phosphorus;
    }
  }

  static String nutrientGroup(AppLocalizations l10n, NutrientGroup group) {
    switch (group) {
      case NutrientGroup.energy:
        return l10n.nutrientGroup_energy;
      case NutrientGroup.macros:
        return l10n.nutrientGroup_macros;
      case NutrientGroup.details:
        return l10n.nutrientGroup_details;
      case NutrientGroup.vitamins:
        return l10n.nutrientGroup_vitamins;
      case NutrientGroup.minerals:
        return l10n.nutrientGroup_minerals;
    }
  }

  static String meal(AppLocalizations l10n, MealType meal) {
    switch (meal) {
      case MealType.breakfast:
        return l10n.mealBreakfast;
      case MealType.lunch:
        return l10n.mealLunch;
      case MealType.dinner:
        return l10n.mealDinner;
      case MealType.snack:
        return l10n.mealSnack;
    }
  }

  static String quantityUnit(AppLocalizations l10n, QuantityUnit unit) {
    switch (unit) {
      case QuantityUnit.g:
        return l10n.commonUnitGram;
      case QuantityUnit.ml:
        return l10n.commonUnitMilliliter;
      case QuantityUnit.portion:
        return l10n.commonUnitPortion;
    }
  }

  static String flow(AppLocalizations l10n, FlowIntensity flow) {
    switch (flow) {
      case FlowIntensity.spotting:
        return l10n.flow_spotting;
      case FlowIntensity.light:
        return l10n.flow_light;
      case FlowIntensity.medium:
        return l10n.flow_medium;
      case FlowIntensity.heavy:
        return l10n.flow_heavy;
    }
  }

  static String area(AppLocalizations l10n, Area area) {
    switch (area) {
      case Area.nutrition:
        return l10n.areaNutrition;
      case Area.cycle:
        return l10n.areaCycle;
      case Area.weight:
        return l10n.areaWeight;
      case Area.symptoms:
        return l10n.areaSymptoms;
    }
  }

  static String weightUnit(AppLocalizations l10n, WeightUnit unit) {
    switch (unit) {
      case WeightUnit.kg:
        return l10n.commonKilogram;
      case WeightUnit.lb:
        return l10n.commonPound;
    }
  }

  static String recordKind(AppLocalizations l10n, RecordKind kind) {
    switch (kind) {
      case RecordKind.food:
        return l10n.foodDetailTitle;
      case RecordKind.diary:
        return l10n.historyKindDiary;
      case RecordKind.water:
        return l10n.historyKindWater;
      case RecordKind.caffeine:
        return l10n.historyKindCaffeine;
      case RecordKind.period:
        return l10n.historyKindPeriod;
      case RecordKind.bleeding:
        return l10n.historyKindBleeding;
      case RecordKind.weight:
        return l10n.historyKindWeight;
      case RecordKind.symptom:
        return l10n.historyKindSymptom;
      case RecordKind.settings:
        return l10n.settingsTitle;
    }
  }

  static String forecastStatus(AppLocalizations l10n, ForecastStatus status) {
    switch (status) {
      case ForecastStatus.noData:
        return l10n.forecastStatus_no_data;
      case ForecastStatus.insufficientData:
        return l10n.forecastStatus_insufficient_data;
      case ForecastStatus.ok:
        return l10n.forecastStatus_ok;
      case ForecastStatus.overdue:
        return l10n.forecastStatus_overdue;
    }
  }

  static String regularity(AppLocalizations l10n, Regularity regularity) {
    switch (regularity) {
      case Regularity.unknown:
        return l10n.regularity_unknown;
      case Regularity.regular:
        return l10n.regularity_regular;
      case Regularity.somewhatVariable:
        return l10n.regularity_somewhat_variable;
      case Regularity.irregular:
        return l10n.regularity_irregular;
    }
  }

  static String confidence(AppLocalizations l10n, Confidence confidence) {
    switch (confidence) {
      case Confidence.none:
        return l10n.confidence_none;
      case Confidence.low:
        return l10n.confidence_low;
      case Confidence.medium:
        return l10n.confidence_medium;
      case Confidence.high:
        return l10n.confidence_high;
    }
  }

  /// Hinweis zu einem Code aus der Lebensmittelnormalisierung.
  static String valueNote(AppLocalizations l10n, String code) {
    switch (code) {
      case 'prepared':
        return l10n.valueNote_prepared;
      case 'serving_values':
        return l10n.valueNote_serving_values;
      case 'basis_assumed_100g':
        return l10n.valueNote_basis_assumed_100g;
      case 'basis_maybe_100ml':
        return l10n.valueNote_basis_maybe_100ml;
      case 'serving_converted':
        return l10n.valueNote_serving_converted;
      case 'per_100ml':
        return l10n.valueNote_per_100ml;
      case 'partly_estimated':
        return l10n.valueNote_partly_estimated;
      case 'density_approx':
        return l10n.valueNote_density_approx;
      default:
        return l10n.valueNote_unknown(code);
    }
  }
}
