import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import 'widgets.dart';
import 'day_detail_screen.dart';
import 'nutrition_screen.dart';
import 'cycle_screen.dart';
import 'weight_screen.dart';
import 'symptoms_screen.dart';
import '../shared/day.dart';
import '../shared/cycle.dart';

class OverviewScreen extends StatefulWidget {
  final VoidCallback? onOpenHistory;
  final VoidCallback? onOpenSettings;

  const OverviewScreen({super.key, this.onOpenHistory, this.onOpenSettings});

  @override
  State<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends State<OverviewScreen> {
  String _date = todayString();

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final visible = data.settings.overviewSections.entries.where((e) => e.value).map((e) => e.key).toList();
    final day = dayOverview(data, _date);
    final weightDisplay = data.settings.weightUnit;
    final forecast = forecastCycle(data.periods, _date, data.settings.locale == 'system'
        ? 'de'
        : data.settings.locale, data.settings.cycleForecastEnabled);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('overview.title')),
        actions: [
          IconButton(icon: const Icon(Icons.search), tooltip: l10n.t('nav.history'), onPressed: widget.onOpenHistory),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.t('nav.settings'), onPressed: widget.onOpenSettings),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          DayNavigator(date: _date, onChanged: (d) => setState(() => _date = d)),
          const SizedBox(height: 8),
          // Tagesdetail-CTA
          Center(
            child: TextButton.icon(
              icon: const Icon(Icons.calendar_month_outlined, size: 18),
              label: Text(l10n.t('overview.openDay')),
              onPressed: () => pushScreen(context, DayDetailScreen(date: _date)),
            ),
          ),
          if (visible.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: InfoBox(
                icon: 'info',
                text: '${l10n.t('overview.allSectionsHidden')}\n${l10n.t('overview.allSectionsHiddenHint')}',
              ),
            ),
          if (visible.contains('nutrition')) _nutritionCard(context, day, l10n),
          if (visible.contains('cycle')) _cycleCard(context, day, forecast, l10n),
          if (visible.contains('weight')) _weightCard(context, day, weightDisplay, l10n),
          if (visible.contains('symptoms')) _symptomsCard(context, day, l10n),
        ],
      ),
    );
  }

  Widget _nutritionCard(BuildContext context, DayOverview day, dynamic l10n) {
    final total = day.nutrition.totals;
    final kcal = total['energyKcal'];
    final protein = total['protein'];
    final carbs = total['carbs'];
    final fat = total['fat'];
    final water = day.nutrition.waterMl;
    final target = context.store.data.settings.targets.caloriesKcal;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => pushScreen(context, const NutritionScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.restaurant_outlined, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(l10n.t('day.nutrition'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8A9083)),
                ],
              ),
              const SizedBox(height: 10),
              if (kcal != null)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${kcal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: Color(0xFF33675B))),
                    const SizedBox(width: 6),
                    Text('kcal', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    if (target != null) ...[
                      const SizedBox(width: 10),
                      Text('/ $target kcal', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  ],
                )
              else
                Text(l10n.t('day.noNutrition'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (protein != null) _chip('P', '${protein.toStringAsFixed(0)} g'),
                  if (carbs != null) _chip('C', '${carbs.toStringAsFixed(0)} g'),
                  if (fat != null) _chip('F', '${fat.toStringAsFixed(0)} g'),
                  if (water > 0) _chip('${water} ml', 'Wasser'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cycleCard(BuildContext context, DayOverview day, CycleForecast forecast, dynamic l10n) {
    final ongoing = day.activePeriods.isNotEmpty;
    final enabled = context.store.data.settings.cycleForecastEnabled;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => pushScreen(context, const CycleScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.water_drop_outlined, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(l10n.t('day.cycle'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8A9083)),
                ],
              ),
              const SizedBox(height: 10),
              if (ongoing)
                Text('${l10n.t('cycle.ongoing')} · ${day.activePeriods.length} ${l10n.t('cycle.history')}', style: TextStyle(fontWeight: FontWeight.w600))
              else if (!enabled)
                Text(l10n.t('overview.stat.diaryOnly'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
              else if (forecast.status == 'too-little-data')
                Text(l10n.t('overview.stat.tooLittle'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
              else if (forecast.status == 'ok' && forecast.nextStart != null)
                Text(
                  '${l10n.t('cycle.nextPeriod')}: ${_formatDate(forecast.nextStart!, context)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                )
              else
                Text(l10n.t('overview.stat.noForecast'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weightCard(BuildContext context, DayOverview day, String units, dynamic l10n) {
    final w = day.weight;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => pushScreen(context, const WeightScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.monitor_weight_outlined, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(l10n.t('day.weight'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              if (w != null)
                Text(
                  units == 'lb'
                      ? '${(w.kg * 2.20462).toStringAsFixed(1)} lb'
                      : '${w.kg.toStringAsFixed(1)} kg',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF33675B)),
                )
              else
                Text(l10n.t('overview.stat.noWeight'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8A9083)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _symptomsCard(BuildContext context, DayOverview day, dynamic l10n) {
    final count = day.symSummary.count;
    final names = day.symSummary.symptoms.take(3).map((s) => s.name).join(', ');
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => pushScreen(context, const SymptomsScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.self_improvement_outlined, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(l10n.t('day.symptoms'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              if (count > 0)
                Text('$count', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF33675B)))
              else
                Text('0', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8A9083)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, String value) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Chip(
          label: Text('$label · $value', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          side: const BorderSide(color: Color(0xFFE5E0D5)),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          backgroundColor: const Color(0xFFFBF9F5),
        ),
      );

  String _formatDate(String date, BuildContext context) {
    final d = DateTime.parse(date);
    return DateFormat('d.M.').format(d);
  }
}
