import 'package:flutter/material.dart';

import '../../core/models/local_date.dart';
import '../../core/models/period_record.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../nutrition/food_detail_log_screen.dart';
import '../nutrition/food_search_screen.dart';
import '../widgets/date_strip.dart';
import '../widgets/entry_dialogs.dart';
import '../widgets/nutrient_breakdown_card.dart';

/// Unified Day Detail bringing together Nutrition, Water/Caffeine, Cycle/Bleeding,
/// Weight, and Symptoms for any selected calendar date (P06).
class DayDetailScreen extends StatefulWidget {
  const DayDetailScreen({
    super.key,
    required this.controller,
    required this.initialDate,
  });

  final AppController controller;
  final LocalDate initialDate;

  @override
  State<DayDetailScreen> createState() => _DayDetailScreenState();
}

class _DayDetailScreenState extends State<DayDetailScreen> {
  late LocalDate _date = widget.initialDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final c = widget.controller;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.dayDetail)),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final snap = c.dayDetail(_date);
          final nutrition = snap.nutrition;
          final unit = c.preferences.weightUnit;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              DateStrip(
                selectedDate: _date,
                today: c.today,
                onDateChanged: (d) => setState(() => _date = d),
              ),
              const SizedBox(height: 12),

              // 1. Nutrition + Water/Caffeine
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.restaurant_outlined,
                            color: MorphColors.nutrition(context),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.navNutrition,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FoodSearchScreen(
                                  controller: c,
                                  targetDate: _date,
                                ),
                              ),
                            ),
                            child: Text('+ ${l10n.add}'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${nutrition.totals.caloriesKcal.round()} kcal · '
                        'P ${l10n.formatNumber(nutrition.totals.proteinG)}g · '
                        '${l10n.isEn ? 'C' : 'KH'} ${l10n.formatNumber(nutrition.totals.carbsG)}g · '
                        'F ${l10n.formatNumber(nutrition.totals.fatG)}g',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          ActionChip(
                            avatar: Icon(
                              Icons.water_drop_outlined,
                              size: 16,
                              color: MorphColors.water(context),
                            ),
                            label: Text('${l10n.water}: ${nutrition.waterMl} ml'),
                            onPressed: () => EntryDialogs.showWaterSheet(
                              context,
                              c,
                              date: _date,
                            ),
                          ),
                          ActionChip(
                            avatar: Icon(
                              Icons.coffee_outlined,
                              size: 16,
                              color: MorphColors.caffeine(context),
                            ),
                            label: Text(
                              '${l10n.caffeine}: ${l10n.formatNumber(nutrition.totalCaffeineMg, decimals: 0)} mg',
                            ),
                            onPressed: () => EntryDialogs.showCaffeineSheet(
                              context,
                              c,
                              date: _date,
                            ),
                          ),
                        ],
                      ),
                      if (nutrition.meals.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        const Divider(),
                        for (final meal in nutrition.meals)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(meal.foodName),
                            subtitle: Text(
                              '${l10n.mealTypeName(meal.mealType)} · '
                              '${l10n.formatNumber(meal.amount)} ${l10n.amountUnitShort(meal.unit)} · '
                              '${meal.computedNutrients.caloriesKcal.round()} kcal',
                            ),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => FoodDetailLogScreen(
                                  controller: c,
                                  food: meal.toSnapshotFoodItem(),
                                  existingEntry: meal,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              NutrientBreakdownCard(
                profile: nutrition.totals,
                recordedKeys: nutrition.recordedNutrients,
              ),
              const SizedBox(height: 12),

              // 2. Cycle / Period
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.water_drop_rounded,
                            color: MorphColors.cycle(context),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.navCycle,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => EntryDialogs.showPeriodDayLogSheet(
                              context,
                              c,
                              date: _date,
                            ),
                            child: Text(l10n.edit),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      if (snap.activePeriod != null)
                        Text(
                          '${l10n.t('Aktive Periode seit', 'Period recorded since')} '
                          '${l10n.formatDate(snap.activePeriod!.startDate)}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      Text(
                        '${l10n.bleedingStrength}: '
                        '${l10n.flowName(snap.periodDayLog?.flow ?? FlowIntensity.none)}',
                      ),
                      if (snap.periodDayLog?.note != null &&
                          snap.periodDayLog!.note!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(snap.periodDayLog!.note!),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3. Weight
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.monitor_weight_outlined,
                            color: MorphColors.weight(context),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.weight,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => EntryDialogs.showWeightSheet(
                              context,
                              c,
                              date: _date,
                            ),
                            child: Text('+ ${l10n.add}'),
                          ),
                        ],
                      ),
                      if (snap.weights.isEmpty)
                        Text(
                          l10n.noEntriesYet,
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      else
                        for (final w in snap.weights)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              '${l10n.formatNumber(w.valueIn(unit))} ${unit.jsonValue}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: w.note != null ? Text(w.note!) : null,
                            onTap: () => EntryDialogs.showWeightSheet(
                              context,
                              c,
                              existing: w,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 4. Symptoms
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.healing_outlined,
                            color: MorphColors.symptom(context),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.symptoms,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          TextButton(
                            onPressed: () => EntryDialogs.showSymptomSheet(
                              context,
                              c,
                              date: _date,
                            ),
                            child: Text('+ ${l10n.add}'),
                          ),
                        ],
                      ),
                      if (snap.symptoms.isEmpty)
                        Text(
                          l10n.noEntriesYet,
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      else
                        for (final s in snap.symptoms)
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            title: Text(s.name),
                            subtitle: s.note != null ? Text(s.note!) : null,
                            trailing: Text(
                              '${s.intensity}/10',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: MorphColors.symptom(context),
                              ),
                            ),
                            onTap: () => EntryDialogs.showSymptomSheet(
                              context,
                              c,
                              existing: s,
                            ),
                          ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}
