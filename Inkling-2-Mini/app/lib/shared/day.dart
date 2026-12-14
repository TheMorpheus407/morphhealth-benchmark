import 'models.dart';
import 'nutrition.dart';

/// Summiert einen vollständigen Tag (Wasser, Koffein, Nährstoffe, Mahlzeiten).
class DayNutrition {
  final String date;
  final List<NutritionEntry> entries; // sortiert nach Uhrzeit
  final List<WaterLog> waterLogs;
  final List<CaffeineLog> caffeineLogs;
  final NutrientValues totals; // alle positiven/übernommenen Werte? nein: Summe einschliesslich null
  final int waterMl;
  final int foodCaffeineMg;
  final int loggedCaffeineMg;
  final double waterProgress; // 0..1 ggf. ohne Ziel

  DayNutrition({
    required this.date,
    required this.entries,
    required this.waterLogs,
    required this.caffeineLogs,
    required this.totals,
    required this.waterMl,
    required this.foodCaffeineMg,
    required this.loggedCaffeineMg,
    required this.waterProgress,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'entries': entries.map((e) => {
              'id': e.id,
              'name': e.foodName,
              if (e.foodBrand != null) 'brand': e.foodBrand,
              if (e.foodBarcode != null) 'barcode': e.foodBarcode,
              'meal': mealName(e.meal),
              'quantity': e.quantity,
              'unit': quantityUnitName(e.unit),
              'when': e.when.toJson(),
              'values': e.scaledValues().toJson(),
            }).toList(),
        'totals': totals.toJson(),
        'waterMl': waterMl,
        'caffeineMg': foodCaffeineMg + loggedCaffeineMg,
        'foodCaffeineMg': foodCaffeineMg,
        'loggedCaffeineMg': loggedCaffeineMg,
      };
}

DayNutrition nutritionDay(HealthData data, String date, int? targetWaterMl) {
  final entries = data.nutritionEntries.where((e) => e.when.date == date).toList()
    ..sort((a, b) => (a.when.time ?? '00:00').compareTo(b.when.time ?? '00:00'));
  final waterLogs = data.waterLogs.where((w) => w.date == date).toList();
  final caffeineLogs = data.caffeineLogs.where((c) => c.date == date).toList();

  var totals = NutrientValues.empty();
  for (final e in entries) {
    totals = totals.added(e.scaledValues());
  }

  int waterMl = 0;
  for (final w in waterLogs) {
    waterMl += w.ml;
  }
  int foodCaffeineMg = 0;
  for (final e in entries) {
    final caffeine = e.scaledValues()['caffeine'];
    if (caffeine != null) foodCaffeineMg += (caffeine * 1000).round();
  }
  int loggedCaffeineMg = 0;
  for (final c in caffeineLogs) {
    loggedCaffeineMg += c.mg;
  }

  final int? target = targetWaterMl ?? data.settings.targets.waterMl;
  final waterProgress = target != null && target > 0 ? (waterMl / target).clamp(0.0, 1.5) : 0.0;
  // Zielvergleich erfolgt relativ; 'waterProgress' ist 1.0 bei 100 % des Ziels.


  return DayNutrition(
    date: date,
    entries: entries,
    waterLogs: waterLogs,
    caffeineLogs: caffeineLogs,
    totals: totals,
    waterMl: waterMl,
    foodCaffeineMg: foodCaffeineMg,
    loggedCaffeineMg: loggedCaffeineMg,
    waterProgress: waterProgress,
  );
}

/// Summe aller Symptome eines Tages (z. B. für Tagesansichten).
class SymptomDaySummary {
  final List<SymptomEntry> symptoms;
  SymptomDaySummary(this.symptoms);

  int get count => symptoms.length;
  double get avgIntensity {
    if (symptoms.isEmpty) return 0.0;
    return symptoms.map((s) => s.intensity).reduce((a, b) => a + b) / symptoms.length;
  }
}

SymptomDaySummary symptomsDay(HealthData data, String date) {
  final list = data.symptoms.where((s) => s.date == date).toList();
  return SymptomDaySummary(list);
}

/// Aggregiert einen ganzen Tag aus den vier Bereichen (für das Tagesdetail).
class DayOverview {
  final String date;
  final DayNutrition nutrition;
  final SymptomDaySummary symSummary;
  final WeightEntry? weight;
  final List<PeriodRecord> activePeriods;
  final List<WaterLog> waterLogs;
  final List<CaffeineLog> caffeineLogs;

  DayOverview({
    required this.date,
    required this.nutrition,
    required this.symSummary,
    required this.weight,
    required this.activePeriods,
    required this.waterLogs,
    required this.caffeineLogs,
  });

  Map<String, dynamic> toJson() => {
        'date': date,
        'nutrition': nutrition.toJson(),
        'symptoms': {
          'count': symSummary.count,
          'avgIntensity': symSummary.avgIntensity,
          'list': symSummary.symptoms.map((s) => s.toJson()).toList(),
        },
        'weight': weight?.toJson(),
        'periods': activePeriods.map((p) => p.toJson()).toList(),
      };
}

DayOverview dayOverview(HealthData data, String date) {
  final nutrition = nutritionDay(data, date, null);
  final symSummary = symptomsDay(data, date);
  WeightEntry? weightEntry;
  for (final w in data.weightEntries) {
    if (w.date == date) {
      weightEntry = w;
      break;
    }
  }
  final activePeriods = data.periods.where((p) => p.isActiveOn(date)).toList();
  return DayOverview(
    date: date,
    nutrition: nutrition,
    symSummary: symSummary,
    weight: weightEntry,
    activePeriods: activePeriods,
    waterLogs: nutrition.waterLogs,
    caffeineLogs: nutrition.caffeineLogs,
  );
}

