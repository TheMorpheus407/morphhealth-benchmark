import 'package:flutter/material.dart';

import '../tracking/tracking.dart';
import 'common.dart';
import 'cycle.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.openArea});
  final ValueChanged<String> openArea;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String? _area;
  DateTimeRange? _range;
  int _revision = -1;
  bool? _english;
  List<_Record> _records = [];

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    setState(change);
    if (_scroll.hasClients && _scroll.offset > 130) _scroll.jumpTo(130);
  }

  Future<void> _dates() async {
    final selected = await showDateRangePicker(
      context: context,
      initialDateRange: _range,
      initialEntryMode: DatePickerEntryMode.input,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (selected != null && mounted) _update(() => _range = selected);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final isEnglish = english(context);
    if (_revision != state.revision || _english != isEnglish) {
      _revision = state.revision;
      _english = isEnglish;
      _records =
          [
            for (final (section, area) in [
              ('entries', 'nutrition'),
              ('drinks', 'nutrition'),
              ('periods', 'cycle'),
              ('weights', 'weight'),
              ('symptoms', 'symptoms'),
            ])
              for (final item in state.rows(section))
                _Record.create(context, state, section, area, item),
          ]..sort((a, b) {
            final dates = b.date.compareTo(a.date);
            if (dates != 0) return dates;
            final times = (b.item['time'] as String? ?? '').compareTo(
              a.item['time'] as String? ?? '',
            );
            return times == 0
                ? (b.item['id'] as String).compareTo(a.item['id'] as String)
                : times;
          });
    }
    final query = _normalize(_search.text.trim());
    final range = _range;
    final from = range == null ? null : dayString(range.start);
    final to = range == null ? null : dayString(range.end);
    final filtered = _area == null && from == null && query.isEmpty
        ? _records
        : _records.where((record) {
            return (_area == null || record.area == _area) &&
                (from == null || record.intersects(from, to!, state.today)) &&
                (query.isEmpty || record.text.contains(query));
          }).toList();
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(context, 'Historie', 'History'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  onChanged: (_) => _update(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: tr(
                      context,
                      'Einträge durchsuchen',
                      'Search diary',
                    ),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr(
                              context,
                              'Suche leeren',
                              'Clear search',
                            ),
                            onPressed: () => _update(_search.clear),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _area ?? '',
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Bereich', 'Area'),
                    prefixIcon: const Icon(Icons.tune),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(tr(context, 'Alle Bereiche', 'All areas')),
                    ),
                    for (final area in areas)
                      DropdownMenuItem(
                        value: area.key,
                        child: Text(area.title(context)),
                      ),
                  ],
                  onChanged: (value) =>
                      _update(() => _area = value == '' ? null : value),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _dates,
                      icon: const Icon(Icons.date_range_outlined, size: 18),
                      label: Text(
                        from == null
                            ? tr(context, 'Datumsbereich', 'Date range')
                            : '${displayDate(context, from)} – ${displayDate(context, to!)}',
                      ),
                    ),
                    if (range != null)
                      IconButton(
                        tooltip: tr(
                          context,
                          'Zeitraum entfernen',
                          'Clear date range',
                        ),
                        onPressed: () => _update(() => _range = null),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  children: [
                    TextButton.icon(
                      icon: Icon(areas[2].icon, size: 19),
                      label: Text(areas[2].title(context)),
                      onPressed: () => widget.openArea('weight'),
                    ),
                    TextButton.icon(
                      icon: Icon(areas[3].icon, size: 19),
                      label: Text(areas[3].title(context)),
                      onPressed: () => widget.openArea('symptoms'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SectionHeading(
                  title: tr(context, 'Einträge', 'Entries'),
                  trailing: filtered.isEmpty
                      ? null
                      : Text(
                          '${filtered.length}',
                          style: const TextStyle(color: quietInk),
                        ),
                ),
              ],
            ),
          ),
        ),
        if (filtered.isEmpty)
          SliverPadding(
            padding: pagePadding,
            sliver: SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.history,
                title: tr(
                  context,
                  'Keine passenden Einträge',
                  'No matching entries',
                ),
                description: _records.isEmpty
                    ? tr(
                        context,
                        'Erfasste Einträge erscheinen hier.',
                        'Your recorded entries will appear here.',
                      )
                    : tr(
                        context,
                        'Passe den Zeitraum, den Bereich oder die Suche an.',
                        'Adjust the date range, area or search.',
                      ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
            sliver: SliverList.builder(
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final record = filtered[index];
                if (record.section == 'periods') {
                  return PeriodTile(period: record.item);
                }
                return TrackEntryTile(
                  kind: record.section,
                  entry: record.item,
                  showDate: true,
                );
              },
            ),
          ),
      ],
    );
  }
}

String _normalize(String text) => text
    .toLowerCase()
    .replaceAll('ä', 'a')
    .replaceAll('ö', 'o')
    .replaceAll('ü', 'u')
    .replaceAll('ß', 'ss');

class _Record {
  _Record(this.section, this.area, this.date, this.text, this.item);
  final String section;
  final String area;
  final String date;
  final String text;
  final Json item;

  factory _Record.create(
    BuildContext context,
    AppState state,
    String section,
    String area,
    Json item,
  ) {
    final date = (item['date'] ?? item['start']) as String;
    final title = areas
        .firstWhere((module) => module.key == area)
        .title(context);
    final values = [
      title,
      date,
      item['note'],
      item['name'],
      item['time'],
      item['end'],
      if (section == 'entries') ...[
        (item['food'] as Json)['name'],
        (item['food'] as Json)['brand'],
        (item['food'] as Json)['barcode'],
        item['meal'],
        switch (item['meal']) {
          'breakfast' => tr(context, 'Frühstück', 'Breakfast'),
          'lunch' => tr(context, 'Mittagessen', 'Lunch'),
          'dinner' => tr(context, 'Abendessen', 'Dinner'),
          _ => tr(context, 'Snack', 'Snack'),
        },
      ],
      if (section == 'weights') ...[
        item['kg'],
        number(context, item['kg'] as num, digits: 2),
        if (state.settings['weightUnit'] == 'lb')
          number(context, (item['kg'] as num) / .45359237, digits: 2),
        state.settings['weightUnit'],
      ],
      if (section == 'drinks') ...[
        item['kind'],
        item['amount'],
        item['kind'] == 'water'
            ? tr(context, 'Wasser', 'Water')
            : tr(context, 'Koffein', 'Caffeine'),
      ],
      if (section == 'periods') ...[
        tr(context, 'Periode', 'Period'),
        for (final flow in (item['flows'] as Json).values.toSet())
          flowName(context, flow as String),
      ],
    ].where((value) => value != null).join(' ');
    return _Record(section, area, date, _normalize(values), item);
  }

  bool intersects(String from, String to, String today) {
    if (section != 'periods') {
      return date.compareTo(from) >= 0 && date.compareTo(to) <= 0;
    }
    final end = item['end'] as String? ?? today;
    if (date.compareTo(to) <= 0 && end.compareTo(from) >= 0) return true;
    return (item['flows'] as Json).keys.any(
      (flow) => flow.compareTo(from) >= 0 && flow.compareTo(to) <= 0,
    );
  }
}
