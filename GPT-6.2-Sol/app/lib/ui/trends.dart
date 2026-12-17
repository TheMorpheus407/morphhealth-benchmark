import 'package:flutter/material.dart';

import '../tracking/widgets.dart';
import 'common.dart';

class NutritionTrends extends StatefulWidget {
  const NutritionTrends({super.key});

  @override
  State<NutritionTrends> createState() => _NutritionTrendsState();
}

class _NutritionTrendsState extends State<NutritionTrends> {
  int _days = 7;
  String _nutrient = 'kcal';

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final options = [
      ...nutrients.take(4),
      const Nutrient('water', 'Wasser', 'Water', 'ml'),
      ...nutrients.skip(4),
    ];
    final nutrient = options.firstWhere((option) => option.key == _nutrient);
    final best = <String, double>{};
    var date = state.date;
    for (var i = 0; i < _days; i++) {
      final day = state.dayNutrition(date);
      final value = _nutrient == 'water'
          ? (day['waterMl'] as num) > 0
                ? day['waterMl'] as num
                : null
          : (day['totals'] as Json)[_nutrient] as num?;
      if (value != null && value.isFinite) best[date] = value.toDouble();
      if (!canShiftDay(date, -1)) break;
      date = shiftDay(date, -1);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Ernährungsverlauf', 'Nutrition trends')),
      ),
      body: ListView(
        padding: pagePadding.add(
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          const DayBar(),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _nutrient,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: tr(
                context,
                'Nährstoff oder Wasser',
                'Nutrient or water',
              ),
            ),
            items: [
              for (final option in options)
                DropdownMenuItem(
                  value: option.key,
                  child: Text(tr(context, option.de, option.en)),
                ),
            ],
            onChanged: (value) => setState(() => _nutrient = value!),
          ),
          const SizedBox(height: 16),
          TrackingTrend(
            values: best,
            endDate: state.date,
            days: _days,
            onDays: (days) => setState(() => _days = days),
            label: tr(context, nutrient.de, nutrient.en),
            minimum: 0,
            unit: nutrient.unit,
            decimals: 3,
          ),
        ],
      ),
    );
  }
}
