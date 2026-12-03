import 'package:flutter/material.dart';

import '../core/model.dart';
import 'app_state.dart';
import 'common.dart';
import 'cycle.dart';
import 'nutrition.dart';
import 'symptoms.dart';
import 'weight.dart';

class HistoryScreen extends StatefulWidget {
  final AppState state;
  const HistoryScreen({super.key, required this.state});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final fromController = TextEditingController();
  final toController = TextEditingController();
  final queryController = TextEditingController();
  String section = 'all';

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l = state.l10n;
    final results = state.repo.searchHistory(
      from: fromController.text.trim().isEmpty ? null : fromController.text.trim(),
      to: toController.text.trim().isEmpty ? null : toController.text.trim(),
      section: section,
      query: queryController.text,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.t('historyTitle'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SectionCard(
            title: l.t('dateRange'),
            children: [
              TextField(
                controller: fromController,
                decoration: InputDecoration(labelText: l.t('dateFrom')),
                onChanged: (_) => setState(() {}),
              ),
              TextField(
                controller: toController,
                decoration: InputDecoration(labelText: l.t('dateTo')),
                onChanged: (_) => setState(() {}),
              ),
              DropdownButtonFormField<String>(
                initialValue: section,
                decoration: InputDecoration(labelText: l.t('section')),
                items: [
                  DropdownMenuItem(value: 'all', child: Text(l.t('allSections'))),
                  for (final key in sectionKeys)
                    DropdownMenuItem(value: key, child: Text(l.section(key))),
                ],
                onChanged: (value) => setState(() => section = value ?? 'all'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: queryController,
                decoration: InputDecoration(
                  labelText: l.t('freeText'),
                  prefixIcon: const Icon(Icons.search),
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('${results.length} ${l.t('entriesFound')}'),
          const SizedBox(height: 6),
          if (results.isEmpty) Text(l.t('noData')),
          for (final result in results)
            Card(
              elevation: 0,
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  child: Icon(switch (result['section']) {
                    'nutrition' => Icons.restaurant_menu,
                    'cycle' => Icons.calendar_month,
                    'weight' => Icons.monitor_weight,
                    _ => Icons.healing,
                  }),
                ),
                title: Text('${result['title']}'),
                subtitle: Text(
                  '${result['date']} · ${result['subtitle']}',
                ),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => _openResult(context, state, result),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openResult(BuildContext context, AppState state,
      Map<String, Object?> result) async {
    final id = result['id'] as String;
    final sectionName = result['section'] as String;
    switch (sectionName) {
      case 'nutrition':
        final consumption = state.repo.data.consumptions
            .where((e) => e.id == id)
            .firstOrNull;
        if (consumption != null) {
          await showConsumptionEditor(context, state, entry: consumption);
        } else {
          final water = state.repo.data.water.where((e) => e.id == id).firstOrNull;
          final caffeine =
              state.repo.data.caffeine.where((e) => e.id == id).firstOrNull;
          if (water != null || caffeine != null) {
            state.selectDay(dayOf(water?.at ?? caffeine!.at));
            state.setNav(1);
          }
        }
      case 'cycle':
        final period = state.repo.data.periods.where((p) => p.id == id).firstOrNull;
        if (period != null) await showPeriodEditor(context, state, period: period);
      case 'weight':
        final weight = state.repo.data.weights.where((e) => e.id == id).firstOrNull;
        if (weight != null) await showWeightEditor(context, state, entry: weight);
      default:
        final symptom =
            state.repo.data.symptoms.where((e) => e.id == id).firstOrNull;
        if (symptom != null) {
          await showSymptomEditor(context, state, symptom: symptom);
        }
    }
  }
}
