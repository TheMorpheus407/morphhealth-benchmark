import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import 'shared.dart';
import 'widgets.dart';
import '../shared/day.dart';
import '../shared/models.dart';
import '../shared/nutrition.dart';

class DayDetailScreen extends StatelessWidget {
  final String date;

  const DayDetailScreen({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final day = dayOverview(data, date);
    final l10n = context.l10n;
    final format = FormatHelper(l10n);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('day.title')),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Center(
            child: Text(
              format.date(date),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 12),
          // Ernährung
          _Card(
            title: l10n.t('day.nutrition'),
            icon: Icons.restaurant_outlined,
            child: day.nutrition.entries.isEmpty
                ? _EmptyLine(l10n.t('day.noNutrition'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...day.nutrition.entries.map((e) => ExpansionTile(
                            dense: true,
                            tilePadding: EdgeInsets.zero,
                            title: Row(
                              children: [
                                Expanded(child: Text(e.foodName, style: const TextStyle(fontWeight: FontWeight.w600))),
                                Text(
                                  '${_quantityText(e)} · ',
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                Text(e.scaledValues()['energyKcal'] != null ? '${displayNutrientValue('energyKcal', e.scaledValues()['energyKcal']!)}' : ''),
                              ],
                            ),
                            children: [_nutritionDetail(context, e)],
                          )),
                      const Divider(height: 24),
                      NutrientRow(label: l10n.t('nutrition.totalKcal'), value: day.nutrition.totals['energyKcal'] != null ? displayNutrientValue('energyKcal', day.nutrition.totals['energyKcal']!) : null),
                      NutrientRow(label: l10n.t('nutrition.total'), value: 'P: ${displayNutrient('protein', day.nutrition.totals['protein'])} · C: ${displayNutrient('carbs', day.nutrition.totals['carbs'])} · F: ${displayNutrient('fat', day.nutrition.totals['fat'])}'),
                    ],
                  ),
          ),
          // Wasser & Koffein
          _Card(
            title: l10n.t('day.water'),
            icon: Icons.water_drop_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: NutrientRow(label: '${l10n.t('day.water')}', value: '${day.nutrition.waterMl} ml')),
                    Expanded(child: NutrientRow(label: l10n.t('day.caffeine'), value: '${day.nutrition.foodCaffeineMg + day.nutrition.loggedCaffeineMg} mg')),
                  ],
                ),
                if (day.nutrition.waterLogs.isNotEmpty)
                  Text('${day.nutrition.waterLogs.length} ${l10n.t('nutrition.entries')}', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
          // Gewicht
          _Card(
            title: l10n.t('day.weight'),
            icon: Icons.monitor_weight_outlined,
            child: day.weight != null
                ? Row(
                    children: [
                      Text(formatWeight(day.weight!.kg, data.settings.weightUnit), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF33675B))),
                      if (day.weight!.time != null)
                        Text('  (${day.weight!.time})', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ],
                  )
                : _EmptyLine(l10n.t('day.noWeight')),
          ),
          // Zyklus
          _Card(
            title: l10n.t('day.cycle'),
            icon: Icons.water_drop_outlined,
            child: day.activePeriods.isEmpty
                ? _EmptyLine(l10n.t('day.noPeriod'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final p in day.activePeriods)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: _periodLine(context, p),
                        ),
                    ],
                  ),
          ),
          // Symptome
          _Card(
            title: l10n.t('day.symptoms'),
            icon: Icons.self_improvement_outlined,
            child: day.symSummary.symptoms.isEmpty
                ? _EmptyLine(l10n.t('day.noSymptoms'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in day.symSummary.symptoms)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(child: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                              Chip(label: Text('${s.intensity}/10')),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _nutritionDetail(BuildContext context, NutritionEntry e) {
    final values = e.scaledValues();
    final entries = <Widget>[];
    final wanted = ['energyKcal', 'protein', 'carbs', 'fat', 'satFat', 'sugars', 'fiber', 'salt', 'sodium', 'caffeine'];
    for (final k in wanted) {
      final v = values[k];
      if (v != null) {
        entries.add(NutrientRow(label: _nutrientLabel(context, k), value: displayNutrientValue(k, v)));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: entries);
  }

  String _nutrientLabel(BuildContext context, String key) {
    final map = <String, String>{
      'energyKcal': 'Kalorien',
      'protein': 'Protein',
      'carbs': 'Kohlenhydrate',
      'fat': 'Fett',
      'satFat': 'gesättigte Fettsäuren',
      'sugars': 'Zucker',
      'fiber': 'Ballaststoffe',
      'salt': 'Salz',
      'sodium': 'Natrium',
      'caffeine': 'Koffein',
    };
    return map[key] ?? key;
  }

  Widget _periodLine(BuildContext context, PeriodRecord p) {
    final intensity = context.l10n.t('cycle.${flowIntensityName(p.intensity)}');
    return Row(
      children: [
        Icon(Icons.water_drop_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text('${p.start} – ${p.end ?? 'läuft'}', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
        const Spacer(),
        Text(intensity, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }

  String _quantityText(NutritionEntry e) {
    final unitLabel = e.unit == QuantityUnit.grams ? 'g' : e.unit == QuantityUnit.milliliters ? 'ml' : 'Portion';
    return '${e.quantity.toStringAsFixed(e.quantity == e.quantity.roundToDouble() ? 0 : 1)} $unitLabel';
  }
}

class _Card extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _Card({required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyLine extends StatelessWidget {
  final String text;

  const _EmptyLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant));
  }
}

class FormatHelper {
  final dynamic l10n;

  FormatHelper(this.l10n);

  String date(String date) {
    final d = DateTime.parse(date);
    final isDe = (l10n.locale ?? 'de').toString().startsWith('de');
    final days = isDe ? ['Sonntag','Montag','Dienstag','Mittwoch','Donnerstag','Freitag','Samstag'] : ['Sunday','Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'];
    return '${days[d.weekday % 7]}, ${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }
}
