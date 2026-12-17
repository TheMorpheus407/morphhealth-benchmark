import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/models/history_item.dart';
import '../../core/models/local_date.dart';
import '../../core/models/user_preferences.dart';
import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../../theme/app_theme.dart';
import '../nutrition/food_detail_log_screen.dart';
import '../overview/day_detail_screen.dart';
import '../widgets/entry_dialogs.dart';

/// Fast cross-domain searchable history across all four health areas (P06).
/// Uses debounced search + virtualized ListView.builder to stay smooth at 10,000+ entries.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _queryCtrl = TextEditingController();
  Timer? _debounce;
  HistoryFilter _filter = const HistoryFilter();
  String _rangePreset = 'all'; // '7d', '28d', '90d', 'all', 'custom'

  @override
  void dispose() {
    _debounce?.cancel();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 140), () {
      if (!mounted) return;
      setState(() {
        _filter = _filter.copyWith(query: value);
      });
    });
  }

  void _setRangePreset(String preset) {
    final today = widget.controller.today;
    setState(() {
      _rangePreset = preset;
      switch (preset) {
        case '7d':
          _filter = _filter.copyWith(
            fromDate: today.subtractDays(6),
            toDate: today,
          );
        case '28d':
          _filter = _filter.copyWith(
            fromDate: today.subtractDays(27),
            toDate: today,
          );
        case '90d':
          _filter = _filter.copyWith(
            fromDate: today.subtractDays(89),
            toDate: today,
          );
        case 'all':
          _filter = _filter.copyWith(clearFromDate: true, clearToDate: true);
      }
    });
  }

  Future<void> _pickCustomRange() async {
    final today = widget.controller.today;
    final initialStart =
        (_filter.fromDate ?? today.subtractDays(27)).toLocalDateTime();
    final initialEnd = (_filter.toDate ?? today).toLocalDateTime();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1990),
      lastDate: DateTime(today.year + 2, 12, 31),
      initialDateRange: DateTimeRange(start: initialStart, end: initialEnd),
    );
    if (range != null) {
      setState(() {
        _rangePreset = 'custom';
        _filter = _filter.copyWith(
          fromDate: LocalDate.fromDateTime(range.start),
          toDate: LocalDate.fromDateTime(range.end),
        );
      });
    }
  }

  void _toggleModule(HealthModule m) {
    final next = Set<HealthModule>.from(_filter.modules);
    if (next.contains(m)) {
      if (next.length > 1) next.remove(m);
    } else {
      next.add(m);
    }
    setState(() => _filter = _filter.copyWith(modules: next));
  }

  Future<void> _openItem(HistoryItem item) async {
    final c = widget.controller;
    switch (item.kind) {
      case HistoryItemKind.meal:
        final meal = c.repository.getMealById(item.id);
        if (meal == null) return;
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => FoodDetailLogScreen(
              controller: c,
              food: meal.toSnapshotFoodItem(),
              existingEntry: meal,
            ),
          ),
        );
      case HistoryItemKind.water:
        final w = c.repository.getWaterById(item.id);
        if (w == null) return;
        await EntryDialogs.showWaterSheet(context, c, existing: w);
      case HistoryItemKind.caffeine:
        final cf = c.repository.getCaffeineById(item.id);
        if (cf == null) return;
        await EntryDialogs.showCaffeineSheet(context, c, existing: cf);
      case HistoryItemKind.period:
        final p = c.repository.getPeriodById(item.id);
        if (p == null) return;
        await EntryDialogs.showPeriodSpanSheet(context, c, existing: p);
      case HistoryItemKind.periodDayLog:
        await EntryDialogs.showPeriodDayLogSheet(
          context,
          c,
          date: item.date,
        );
      case HistoryItemKind.weight:
        final w = c.repository.getWeightById(item.id);
        if (w == null) return;
        await EntryDialogs.showWeightSheet(context, c, existing: w);
      case HistoryItemKind.symptom:
        final s = c.repository.getSymptomById(item.id);
        if (s == null) return;
        await EntryDialogs.showSymptomSheet(context, c, existing: s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = widget.controller.searchHistory(_filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _queryCtrl,
                onChanged: _onQueryChanged,
                decoration: InputDecoration(
                  hintText: l10n.searchHistoryHint,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _queryCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _queryCtrl.clear();
                            setState(
                              () => _filter = _filter.copyWith(query: ''),
                            );
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final mod in HealthModule.values) ...[
                      FilterChip(
                        label: Text(l10n.moduleName(mod)),
                        selected: _filter.modules.contains(mod),
                        onSelected: (_) => _toggleModule(mod),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final preset in [
                      ('all', l10n.allTime),
                      ('7d', l10n.days7),
                      ('28d', l10n.days28),
                      ('90d', l10n.days90),
                    ]) ...[
                      ChoiceChip(
                        label: Text(preset.$2),
                        selected: _rangePreset == preset.$1,
                        onSelected: (_) => _setRangePreset(preset.$1),
                      ),
                      const SizedBox(width: 6),
                    ],
                    ActionChip(
                      avatar: const Icon(Icons.date_range_outlined, size: 16),
                      label: Text(
                        _rangePreset == 'custom' &&
                                _filter.fromDate != null &&
                                _filter.toDate != null
                            ? '${l10n.formatShortDate(_filter.fromDate!)}–${l10n.formatShortDate(_filter.toDate!)}'
                            : l10n.dateRange,
                      ),
                      onPressed: _pickCustomRange,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    l10n.resultsCount(results.length),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const Spacer(),
                  if (_filter.query.isNotEmpty ||
                      _rangePreset != 'all' ||
                      _filter.modules.length != HealthModule.values.length)
                    TextButton(
                      onPressed: () {
                        _queryCtrl.clear();
                        setState(() {
                          _rangePreset = 'all';
                          _filter = const HistoryFilter();
                        });
                      },
                      child: Text(l10n.clearFilters),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: results.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.noSearchResults,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: results.length,
                  itemBuilder: (ctx, i) {
                    final item = results[i];
                    return _HistoryCardTile(
                      item: item,
                      onTap: () => _openItem(item),
                      onOpenDay: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DayDetailScreen(
                            controller: widget.controller,
                            initialDate: item.date,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _HistoryCardTile extends StatelessWidget {
  const _HistoryCardTile({
    required this.item,
    required this.onTap,
    required this.onOpenDay,
  });

  final HistoryItem item;
  final VoidCallback onTap;
  final VoidCallback onOpenDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (IconData icon, Color color) = switch (item.kind) {
      HistoryItemKind.meal => (
          Icons.restaurant_outlined,
          MorphColors.nutrition(context),
        ),
      HistoryItemKind.water => (
          Icons.water_drop_outlined,
          MorphColors.water(context),
        ),
      HistoryItemKind.caffeine => (
          Icons.coffee_outlined,
          MorphColors.caffeine(context),
        ),
      HistoryItemKind.period || HistoryItemKind.periodDayLog => (
          Icons.water_drop_rounded,
          MorphColors.cycle(context),
        ),
      HistoryItemKind.weight => (
          Icons.monitor_weight_outlined,
          MorphColors.weight(context),
        ),
      HistoryItemKind.symptom => (
          Icons.healing_outlined,
          MorphColors.symptom(context),
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            foregroundColor: color,
            child: Icon(icon, size: 20),
          ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.subtitle != null)
                Text(
                  item.subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              if (item.note != null && item.note!.isNotEmpty)
                Text(
                  item.note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          trailing: TextButton(
            onPressed: onOpenDay,
            child: Text(
              l10n.formatShortDate(item.date),
              style: const TextStyle(
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
