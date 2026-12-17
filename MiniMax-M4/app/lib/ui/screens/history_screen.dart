import 'dart:async';

import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../record_text.dart';
import '../widgets/common.dart';
import 'day_detail_screen.dart';
import 'record_navigation.dart';

/// Durchsuchbare Historie über alle vier Bereiche.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const int _pageSize = 100;

  final TextEditingController _text = TextEditingController();
  Timer? _debounce;
  String _query = '';
  final Set<Area> _areas = <Area>{};
  LocalDate? _from;
  LocalDate? _to;
  int _limit = _pageSize;

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _onTextChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 300),
      () => setState(() => _query = value.trim()),
    );
  }

  void _resetFilters() {
    setState(() {
      _text.clear();
      _query = '';
      _areas.clear();
      _from = null;
      _to = null;
      _limit = _pageSize;
    });
  }

  Future<void> _pickFrom() async {
    final picked = await pickDate(context, _from ?? widget.controller.today);
    if (picked == null) return;
    setState(() {
      _from = picked;
      if (_to != null && _to!.isBefore(picked)) {
        _to = picked;
      }
      _limit = _pageSize;
    });
  }

  Future<void> _pickTo() async {
    final picked = await pickDate(context, _to ?? widget.controller.today);
    if (picked == null) return;
    setState(() {
      _to = picked;
      if (_from != null && _from!.isAfter(picked)) {
        _from = picked;
      }
      _limit = _pageSize;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = widget.controller;
    final hits = controller.app.history.searchAll(
      HistoryQuery(
        text: _query.isEmpty ? null : _query,
        areas: _areas,
        from: _from,
        to: _to,
      ),
    );
    final visible = hits.length > _limit ? hits.sublist(0, _limit) : hits;
    final activeFilters = (_query.isEmpty ? 0 : 1) +
        (_areas.isEmpty ? 0 : 1) +
        (_from != null || _to != null ? 1 : 0);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                TextField(
                  controller: _text,
                  onChanged: _onTextChanged,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: l10n.historySearchHintLong,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _text.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: l10n.commonClear,
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _debounce?.cancel();
                              setState(() {
                                _text.clear();
                                _query = '';
                              });
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilterChip(
                      label: Text(l10n.commonAll),
                      selected: _areas.isEmpty,
                      onSelected: (_) => setState(() {
                        _areas.clear();
                        _limit = _pageSize;
                      }),
                    ),
                    ...Area.values.map(
                      (area) => FilterChip(
                        label: Text(Labels.area(l10n, area)),
                        selected: _areas.contains(area),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            _areas.add(area);
                          } else {
                            _areas.remove(area);
                          }
                          _limit = _pageSize;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _from == null
                              ? l10n.historyFilterFrom
                              : Fmt.shortDate(context, _from!),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: _pickFrom,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          _to == null
                              ? l10n.historyFilterTo
                              : Fmt.shortDate(context, _to!),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: _pickTo,
                      ),
                    ),
                    if (_from != null || _to != null)
                      IconButton(
                        tooltip: l10n.commonClear,
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() {
                          _from = null;
                          _to = null;
                          _limit = _pageSize;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.historyResults(hits.length) +
                            (activeFilters > 0
                                ? ' · ${l10n.historyFilterActive(activeFilters)}'
                                : ''),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    if (activeFilters > 0)
                      TextButton(
                        onPressed: _resetFilters,
                        child: Text(l10n.historyClearFilters),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (hits.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: EmptyHint(text: l10n.historyEmpty),
                  ),
              ]),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList.builder(
              itemCount: visible.length + (visible.length < hits.length ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= visible.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.expand_more),
                      label: Text(l10n.historyLoadMore(hits.length - visible.length)),
                      onPressed: () => setState(() => _limit += _pageSize),
                    ),
                  );
                }
                final hit = visible[index];
                final note = RecordText.note(hit.record);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Icon(RecordText.icon(hit.record)),
                      title: Text(RecordText.title(context, hit.record)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            <String>[
                              if (RecordText.dateTime(context, hit.record) != null)
                                RecordText.dateTime(context, hit.record)!,
                              RecordText.subtitle(context, hit.record),
                            ].join(' · '),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (note != null)
                            Text(
                              note,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                      isThreeLine: note != null,
                      trailing: hit.record is DiaryEntry
                          ? PopupMenuButton<String>(
                              tooltip: l10n.commonMenu,
                              onSelected: (value) {
                                final record = hit.record;
                                switch (value) {
                                  case 'repeat':
                                    if (record is DiaryEntry) {
                                      repeatDiaryEntry(
                                        context,
                                        controller,
                                        record,
                                        date: controller.today,
                                      );
                                    }
                                  case 'edit':
                                    openRecordEditor(context, controller, record);
                                  case 'day':
                                    _openDay(context, hit.date);
                                }
                              },
                              itemBuilder: (context) =>
                                  <PopupMenuEntry<String>>[
                                PopupMenuItem<String>(
                                  value: 'repeat',
                                  child: Text(l10n.nutritionEntryRepeat),
                                ),
                                PopupMenuItem<String>(
                                  value: 'edit',
                                  child: Text(l10n.historyEditEntry),
                                ),
                                PopupMenuItem<String>(
                                  value: 'day',
                                  child: Text(l10n.historyOpenDay),
                                ),
                              ],
                            )
                          : IconButton(
                              tooltip: l10n.historyOpenDay,
                              icon: const Icon(Icons.view_day_outlined),
                              onPressed: () => _openDay(context, hit.date),
                            ),
                      onTap: () => openRecordEditor(context, controller, hit.record),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openDay(BuildContext context, LocalDate date) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DayDetailScreen(controller: widget.controller, date: date),
      ),
    );
  }
}
