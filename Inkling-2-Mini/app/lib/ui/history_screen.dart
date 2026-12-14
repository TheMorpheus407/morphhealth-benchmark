import 'package:flutter/material.dart';

import '../core/l10n_ext.dart';
import 'dart:async';
import 'shared.dart';
import 'widgets.dart';
import '../shared/models.dart';
import '../core/date_utils.dart';
import 'nutrition_add_screen.dart';
import 'weight_form_screen.dart';
import 'symptom_screen.dart';
import 'period_screen.dart';

/// Durchsuchbare Historie über alle vier Bereiche.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

enum _HistoryArea { all, nutrition, cycle, weight, symptoms }

class _HistoryItem {
  final _HistoryArea area;
  final String date;
  final String title;
  final String subtitle;
  final FutureOr<void> Function() onTap;
  final FutureOr<void> Function()? onDelete;
  final String? trailing;

  _HistoryItem({
    required this.area,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onDelete,
    this.trailing,
  });
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _query = '';
  _HistoryArea _area = _HistoryArea.all;
  String? _from;
  String? _to;

  DateTime _startOfMonth() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  List<_HistoryItem> _collect() {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;
    final items = <_HistoryItem>[];

    // Ernährung
    if (_area == _HistoryArea.all || _area == _HistoryArea.nutrition) {
      for (final e in data.nutritionEntries) {
        final kcal = e.scaledValues()['energyKcal'];
        items.add(_HistoryItem(
          area: _HistoryArea.nutrition,
          date: e.when.date,
          title: e.foodName,
          subtitle: '${_mealLabel(e.meal, l10n)} · ${e.quantity.toStringAsFixed(e.quantity == e.quantity.roundToDouble() ? 0 : 1)}${_unitLabel(e, l10n)}',
          trailing: kcal != null ? '${kcal.toStringAsFixed(0)} kcal' : null,
          onTap: () => pushScreen(context, NutritionAddScreen(date: e.when.date, entry: e, isEdit: true)),
          onDelete: () => context.store.deleteNutritionEntry(e.id),
        ));
      }
    }

    // Gewicht
    if (_area == _HistoryArea.all || _area == _HistoryArea.weight) {
      for (final w in data.weightEntries) {
        items.add(_HistoryItem(
          area: _HistoryArea.weight,
          date: w.date,
          title: formatWeight(w.kg, data.settings.weightUnit),
          subtitle: w.time ?? '',
          trailing: null,
          onTap: () => pushScreen(context, WeightFormScreen(entry: w)),
          onDelete: () => context.store.deleteWeight(w.id),
        ));
      }
    }

    // Symptome
    if (_area == _HistoryArea.all || _area == _HistoryArea.symptoms) {
      for (final s in data.symptoms) {
        items.add(_HistoryItem(
          area: _HistoryArea.symptoms,
          date: s.date,
          title: s.name,
          subtitle: s.time != null ? '${s.date} · ${s.time}' : s.date,
          trailing: '${s.intensity}/10',
          onTap: () => pushScreen(context, SymptomScreen(entry: s)),
          onDelete: () => context.store.deleteSymptom(s.id),
        ));
      }
    }

    // Zyklus
    if (_area == _HistoryArea.all || _area == _HistoryArea.cycle) {
      for (final p in data.periods) {
        items.add(_HistoryItem(
          area: _HistoryArea.cycle,
          date: p.start,
          title: '${p.start} – ${p.end ?? l10n.t('cycle.ongoing')}',
          subtitle: l10n.t('cycle.${flowIntensityName(p.intensity)}'),
          onTap: () => pushScreen(context, PeriodScreen(period: p)),
          onDelete: () => context.store.deletePeriod(p.id),
        ));
      }
    }

    // Filter: Zeitraum
    final from = _from;
    final to = _to;
    var filtered = items;
    if (from != null) filtered = filtered.where((i) => i.date.compareTo(from) >= 0).toList();
    if (to != null) filtered = filtered.where((i) => i.date.compareTo(to) <= 0).toList();

    // Filter: Freitext
    if (_query.trim().isNotEmpty) {
      final q = _query.trim().toLowerCase();
      filtered = filtered.where((i) => i.title.toLowerCase().contains(q) || i.subtitle.toLowerCase().contains(q)).toList();
    }

    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  }

  String _mealLabel(Meal meal, dynamic l10n) => switch (meal) {
        Meal.breakfast => l10n.t('nutrition.meals.breakfast'),
        Meal.lunch => l10n.t('nutrition.meals.lunch'),
        Meal.dinner => l10n.t('nutrition.meals.dinner'),
        Meal.snack => l10n.t('nutrition.meals.snack'),
      };

  String _unitLabel(NutritionEntry e, dynamic l10n) => switch (e.unit) {
        QuantityUnit.grams => 'g',
        QuantityUnit.milliliters => 'ml',
        QuantityUnit.portions => l10n.t('nutrition.foodDetails.servings'),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = _collect();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('history.title'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.t('history.searchHint'),
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          // Filtere: Bereich & Zeitraum
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              children: [
                for (final area in [_HistoryArea.all, _HistoryArea.nutrition, _HistoryArea.cycle, _HistoryArea.weight, _HistoryArea.symptoms])
                  FilterChip(
                    label: Text(_areaLabel(area, l10n)),
                    selected: _area == area,
                    onSelected: (_) => setState(() => _area = area),
                    visualDensity: VisualDensity.compact,
                  ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 14),
                  label: Text(_from == null ? l10n.t('history.from') : _from!),
                  onPressed: () => _pickDateRange(context, isFrom: true),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_outlined, size: 14),
                  label: Text(_to == null ? l10n.t('history.to') : _to!),
                  onPressed: () => _pickDateRange(context, isFrom: false),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.search_off,
                    title: l10n.t('history.empty'),
                    subtitle: l10n.t('history.emptyHint'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 24),
                    itemCount: items.length,
                    itemBuilder: (context, i) => _historyTile(context, items[i]),
                  ),
          ),
        ],
      ),
    );
  }

  String _areaLabel(_HistoryArea area, dynamic l10n) => switch (area) {
        _HistoryArea.all => l10n.t('history.all'),
        _HistoryArea.nutrition => l10n.t('history.area.nutrition'),
        _HistoryArea.cycle => l10n.t('history.area.cycle'),
        _HistoryArea.weight => l10n.t('history.area.weight'),
        _HistoryArea.symptoms => l10n.t('history.area.symptoms'),
      };

  Widget _historyTile(BuildContext context, _HistoryItem item) {
    final l10n = context.l10n;
    final icon = switch (item.area) {
      _HistoryArea.nutrition => Icons.restaurant_outlined,
      _HistoryArea.cycle => Icons.water_drop_outlined,
      _HistoryArea.weight => Icons.monitor_weight_outlined,
      _HistoryArea.symptoms => Icons.self_improvement_outlined,
      _HistoryArea.all => Icons.history,
    };
    final areaLabel = switch (item.area) {
      _HistoryArea.nutrition => l10n.t('history.result.nutrition'),
      _HistoryArea.cycle => l10n.t('history.result.cycle'),
      _HistoryArea.weight => l10n.t('history.result.weight'),
      _HistoryArea.symptoms => l10n.t('history.result.symptoms'),
      _HistoryArea.all => l10n.t('history.all'),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Card(
        child: ListTile(
          dense: true,
          onTap: () async {
            await item.onTap();
            setState(() {});
          },
          leading: Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${item.date} · $areaLabel${item.subtitle.isNotEmpty ? ' · ' + item.subtitle : ''}'),
          trailing: item.trailing != null ? Text(item.trailing!, style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF33675B))) : null,
        ),
      ),
    );
  }

  Future<void> _pickDateRange(BuildContext context, {required bool isFrom}) async {
    final current = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked == null) return;
    setState(() {
      final formatted = '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      if (isFrom) {
        _from = formatted;
      } else {
        _to = formatted;
      }
    });
  }
}
