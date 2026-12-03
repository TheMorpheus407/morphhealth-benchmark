import 'package:flutter/material.dart';

import '../core/cycle.dart';
import '../core/model.dart';
import 'app_state.dart';
import 'common.dart';
import 'top_actions.dart';
import 'nutrition.dart';

class OverviewScreen extends StatelessWidget {
  final AppState state;
  const OverviewScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final l = state.l10n;
    final day = state.selectedDay;
    final summary = state.repo.daySummary(day);
    final forecast = state.forecast(day);
    final visible = state.settings.visibleSections;
    final weights = state.repo.data.weights.toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final daySymptoms = state.repo.data.symptoms
        .where((s) => dayOf(s.at) == day)
        .length;
    final trendValues = state.repo
        .trend(state.trendNutrient, state.trendDays, day)
        .map((point) => (point['value'] as num).toDouble())
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('${l.t('overviewTitle')} · ${l.t('appName')}'),
        actions: [
          TopActions(state: state),
          IconButton(
            tooltip: l.t('dayDetail'),
            icon: const Icon(Icons.article_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    DayDetailScreen(state: state, day: state.selectedDay),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(l.t('tagline'), style: Theme.of(context).textTheme.bodyMedium),
          ),
          DayNavigator(
            day: day,
            l: l,
            onPrevious: () => state.selectDay(addDays(day, -1)),
            onNext: () => state.selectDay(addDays(day, 1)),
            onToday: () => state.selectDay(dateKey(DateTime.now())),
          ),
          SectionCard(
            title: l.t('visibleSections'),
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final section in const [
                    'nutrition', 'cycle', 'weight', 'symptoms'
                  ])
                    FilterChip(
                      label: Text(l.section(section)),
                      selected: visible.contains(section),
                      onSelected: (_) {
                        final next = visible.contains(section)
                            ? visible.where((s) => s != section).toList()
                            : [...visible, section];
                        state.updateSettings(
                            state.settings.copyWith(visibleSections: next));
                      },
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty) Text(l.t('noSections')),
          if (visible.contains('nutrition'))
            _card(
              context,
              title: l.t('sectionNutrition'),
              icon: Icons.restaurant_menu,
              lines: [
                '${l.t('calories')}: ${fmt(summary.totals['kcal'] ?? 0, 0)} kcal',
                '${l.t('water')}: ${fmt(summary.waterMl, 0)} ml',
                '${l.t('caffeine')}: ${fmt(summary.caffeineMg, 0)} mg',
              ],
              onTap: () => state.setNav(1),
            ),
          if (visible.contains('cycle'))
            _card(
              context,
              title: l.t('sectionCycle'),
              icon: Icons.calendar_month,
              lines: [
                l.phase(forecast.phase),
                '${l.t('nextStart')}: ${forecast.predictedStart ?? l.t('none')}',
                '${l.t('confidence')}: ${l.confidence(forecast.confidence)}',
              ],
              onTap: () => state.setNav(2),
            ),
          if (visible.contains('weight'))
            _card(
              context,
              title: l.t('sectionWeight'),
              icon: Icons.monitor_weight,
              lines: weights.isEmpty
                  ? [l.t('noWeights')]
                  : [
                      '${weights.first.date}: '
                      '${fmt(weights.first.kg)} kg',
                    ],
              onTap: () => state.setNav(3),
            ),
          if (visible.contains('symptoms'))
            _card(
              context,
              title: l.t('sectionSymptoms'),
              icon: Icons.healing,
              lines: ['${l.t('entries')}: $daySymptoms'],
              onTap: () => state.setNav(4),
            ),
          const SizedBox(height: 12),
          SectionCard(
            title: l.t('trend'),
            children: [
              DropdownButtonFormField<String>(
                initialValue: state.trendNutrient,
                decoration: InputDecoration(labelText: l.t('nutrient')),
                items: [
                  for (final key in [
                    'kcal', 'protein_g', 'carbs_g', 'fat_g', 'water_ml', 'caffeine_mg'
                  ])
                    DropdownMenuItem(value: key, child: Text(switch (key) {
                      'water_ml' => l.t('water'),
                      'caffeine_mg' => l.t('caffeine'),
                      _ => l.nutrient(key),
                    })),
                ],
                onChanged: (value) {
                  state.trendNutrient = value ?? 'kcal';
                  state.refresh();
                },
              ),
              const SizedBox(height: 8),
              LineChart(values: trendValues),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text(l.t('last7Days')),
                    selected: state.trendDays == 7,
                    onSelected: (_) {
                      state.trendDays = 7;
                      state.refresh();
                    },
                  ),
                  FilterChip(
                    label: Text(l.t('last28Days')),
                    selected: state.trendDays == 28,
                    onSelected: (_) {
                      state.trendDays = 28;
                      state.refresh();
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<String> lines,
    required VoidCallback onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: Icon(icon, size: 32),
            title: Text(title,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines.map((line) => Text(line)).toList(),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onTap,
          ),
        ),
      );
}
