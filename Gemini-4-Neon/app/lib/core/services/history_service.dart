import '../models/food_item.dart';
import '../models/history_item.dart';
import '../models/hydration_entry.dart';
import '../models/local_date.dart';
import '../models/meal_entry.dart';
import '../models/period_record.dart';
import '../models/symptom_entry.dart';
import '../models/user_preferences.dart';
import '../models/weight_entry.dart';
import '../storage/health_repository.dart';
import 'cycle_service.dart';
import 'nutrition_service.dart';

/// Unified single-day view combining all four health domains (P06).
class DayDetailSnapshot {
  const DayDetailSnapshot({
    required this.date,
    required this.nutrition,
    required this.activePeriod,
    required this.periodDayLog,
    required this.weights,
    required this.symptoms,
  });

  final LocalDate date;
  final DailyNutritionSummary nutrition;
  final PeriodRecord? activePeriod;
  final PeriodDayLog? periodDayLog;
  final List<WeightEntry> weights;
  final List<SymptomEntry> symptoms;

  bool get hasAnyData =>
      nutrition.meals.isNotEmpty ||
      nutrition.waters.isNotEmpty ||
      nutrition.caffeines.isNotEmpty ||
      activePeriod != null ||
      periodDayLog != null ||
      weights.isNotEmpty ||
      symptoms.isNotEmpty;
}

/// Fast cross-domain history search & day detail aggregation (P06).
///
/// Designed to filter and sort 10,000+ diary entries in a few milliseconds.
class HistoryService {
  const HistoryService(
    this.repository,
    this.nutritionService,
    this.cycleService,
  );

  final HealthRepository repository;
  final NutritionService nutritionService;
  final CycleService cycleService;

  DayDetailSnapshot dayDetail(LocalDate date, {LocalDate? referenceToday}) {
    return DayDetailSnapshot(
      date: date,
      nutrition: nutritionService.summarizeDay(date),
      activePeriod: cycleService.periodCoveringDate(
        date,
        referenceToday: referenceToday ?? repository.clock.today(),
      ),
      periodDayLog: repository.periodDayLogForDate(date),
      weights: repository.weightsForDate(date),
      symptoms: repository.symptomsForDate(date),
    );
  }

  /// Searches across all four domains by date range, active module filter,
  /// and case-insensitive multi-token free text.
  List<HistoryItem> search(
    HistoryFilter filter, {
    String languageCode = 'de',
    WeightUnit? weightUnit,
  }) {
    final unit = weightUnit ?? repository.preferences.weightUnit;
    final tokens = filter.query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final from = filter.fromDate;
    final to = filter.toDate;
    final modules = filter.modules;
    final isEn = languageCode == 'en';

    bool inRange(LocalDate d) {
      if (from != null && d.isBefore(from)) return false;
      if (to != null && d.isAfter(to)) return false;
      return true;
    }

    bool matchesTokens(String haystack) {
      if (tokens.isEmpty) return true;
      for (final token in tokens) {
        if (!haystack.contains(token)) return false;
      }
      return true;
    }

    final results = <HistoryItem>[];

    if (modules.contains(HealthModule.nutrition)) {
      for (final MealEntry m in repository.allMeals) {
        if (!inRange(m.localDate)) continue;
        final mealLabel = _mealTypeLabel(m.mealType, isEn);
        final kcal = m.computedNutrients.caloriesKcal.round();
        final unitStr = _amountUnitLabel(m.unit, isEn);
        final amtStr = _fmtNum(m.amount);
        final subtitle = '$mealLabel · $amtStr $unitStr · $kcal kcal';
        final hay =
            '${m.foodName} ${m.brand ?? ''} ${m.barcode ?? ''} $mealLabel ${m.note ?? ''} ${m.localDate.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: m.id,
            module: HealthModule.nutrition,
            kind: HistoryItemKind.meal,
            date: m.localDate,
            sortKey: m.timestamp,
            title: m.foodName,
            subtitle: subtitle,
            note: m.note,
            searchableText: hay,
          ),
        );
      }

      for (final WaterEntry w in repository.allWaters) {
        if (!inRange(w.localDate)) continue;
        final title = isEn ? 'Water (${w.amountMl} ml)' : 'Wasser (${w.amountMl} ml)';
        final hay =
            'wasser water ${w.amountMl} ml ${w.note ?? ''} ${w.localDate.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: w.id,
            module: HealthModule.nutrition,
            kind: HistoryItemKind.water,
            date: w.localDate,
            sortKey: w.timestamp,
            title: title,
            subtitle: '${w.amountMl} ml',
            note: w.note,
            searchableText: hay,
          ),
        );
      }

      for (final CaffeineEntry c in repository.allCaffeines) {
        if (!inRange(c.localDate)) continue;
        final label = (c.label != null && c.label!.isNotEmpty)
            ? c.label!
            : (isEn ? 'Caffeine' : 'Koffein');
        final amt = _fmtNum(c.amountMg);
        final hay =
            'koffein caffeine $label $amt mg ${c.note ?? ''} ${c.localDate.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: c.id,
            module: HealthModule.nutrition,
            kind: HistoryItemKind.caffeine,
            date: c.localDate,
            sortKey: c.timestamp,
            title: label,
            subtitle: '$amt mg ${isEn ? 'caffeine' : 'Koffein'}',
            note: c.note,
            searchableText: hay,
          ),
        );
      }
    }

    if (modules.contains(HealthModule.cycle)) {
      for (final PeriodRecord p in repository.allPeriods) {
        if (!inRange(p.startDate)) continue;
        final endText = p.endDate != null
            ? ' – ${p.endDate!.toIsoString()} (${p.durationDays} ${isEn ? 'days' : 'Tage'})'
            : (isEn ? ' (ongoing)' : ' (laufend)');
        final title = isEn ? 'Period' : 'Periode';
        final subtitle = '${p.startDate.toIsoString()}$endText';
        final hay =
            'periode period zyklus cycle ${p.startDate.toIsoString()} ${p.endDate?.toIsoString() ?? ''} ${p.note ?? ''}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: p.id,
            module: HealthModule.cycle,
            kind: HistoryItemKind.period,
            date: p.startDate,
            sortKey: '${p.startDate.toIsoString()}T23:59:59Z',
            title: title,
            subtitle: subtitle,
            note: p.note,
            searchableText: hay,
          ),
        );
      }

      for (final PeriodDayLog log in repository.allPeriodDayLogs) {
        if (!inRange(log.date)) continue;
        final flowLabel = _flowLabel(log.flow, isEn);
        final title = isEn ? 'Cycle day: $flowLabel' : 'Zyklustag: $flowLabel';
        final hay =
            'zyklus cycle blutung bleeding spotting $flowLabel ${log.flow.jsonValue} ${log.note ?? ''} ${log.date.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: log.date.toIsoString(),
            module: HealthModule.cycle,
            kind: HistoryItemKind.periodDayLog,
            date: log.date,
            sortKey: '${log.date.toIsoString()}T12:00:00Z',
            title: title,
            subtitle: flowLabel,
            note: log.note,
            searchableText: hay,
          ),
        );
      }
    }

    if (modules.contains(HealthModule.weight)) {
      for (final WeightEntry w in repository.allWeights) {
        if (!inRange(w.date)) continue;
        final displayVal = w.valueIn(unit).toStringAsFixed(1);
        final title = '$displayVal ${unit.jsonValue}';
        final hay =
            'gewicht weight $displayVal ${unit.jsonValue} ${w.weightKg.toStringAsFixed(1)} kg ${w.note ?? ''} ${w.date.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: w.id,
            module: HealthModule.weight,
            kind: HistoryItemKind.weight,
            date: w.date,
            sortKey: '${w.date.toIsoString()}T08:00:00Z',
            title: isEn ? 'Weight: $title' : 'Gewicht: $title',
            subtitle: title,
            note: w.note,
            searchableText: hay,
          ),
        );
      }
    }

    if (modules.contains(HealthModule.symptoms)) {
      for (final SymptomEntry s in repository.allSymptoms) {
        if (!inRange(s.localDate)) continue;
        final subtitle = isEn
            ? 'Intensity ${s.intensity}/10'
            : 'Intensität ${s.intensity}/10';
        final hay =
            'symptom ${s.name} ${s.intensity}/10 ${s.note ?? ''} ${s.localDate.toIsoString()}'
                .toLowerCase();
        if (!matchesTokens(hay)) continue;
        results.add(
          HistoryItem(
            id: s.id,
            module: HealthModule.symptoms,
            kind: HistoryItemKind.symptom,
            date: s.localDate,
            sortKey: s.timestamp,
            title: s.name,
            subtitle: subtitle,
            note: s.note,
            searchableText: hay,
          ),
        );
      }
    }

    results.sort((a, b) {
      final dateCmp = b.date.compareTo(a.date);
      if (dateCmp != 0) return dateCmp;
      return b.sortKey.compareTo(a.sortKey);
    });
    return results;
  }

  static String _mealTypeLabel(MealType t, bool isEn) => switch (t) {
        MealType.breakfast => isEn ? 'Breakfast' : 'Frühstück',
        MealType.lunch => isEn ? 'Lunch' : 'Mittagessen',
        MealType.dinner => isEn ? 'Dinner' : 'Abendessen',
        MealType.snack => 'Snack',
      };

  static String _amountUnitLabel(AmountUnit u, bool isEn) => switch (u) {
        AmountUnit.g => 'g',
        AmountUnit.ml => 'ml',
        AmountUnit.serving => isEn ? 'serving' : 'Portion',
      };

  static String _flowLabel(FlowIntensity f, bool isEn) => switch (f) {
        FlowIntensity.none => isEn ? 'None' : 'Keine Blutung',
        FlowIntensity.spotting => isEn ? 'Spotting' : 'Spotting / Schmierblutung',
        FlowIntensity.light => isEn ? 'Light' : 'Leicht',
        FlowIntensity.medium => isEn ? 'Medium' : 'Mittel',
        FlowIntensity.heavy => isEn ? 'Heavy' : 'Stark',
      };

  static String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}
