import 'package:flutter/material.dart';
import 'shared.dart';
import 'entries.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});
  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final search = TextEditingController();
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Area? area;
  DateTimeRange? range;
  Document? previous;
  List<(JournalEntry, String)> indexed = [];
  Future<void> chooseRange() async {
    final firstYear = indexed.isEmpty
        ? 1900
        : DateTime.parse(indexed.last.$1.date).year;
    final today = dateKey(DateTime.now());
    final lastYear = indexed.fold<int>(2200, (year, e) {
      final y = int.parse(e.$1.end(today).substring(0, 4));
      return y > year ? y : year;
    });
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: range,
      firstDate: DateTime(firstYear < 1900 ? firstYear : 1900),
      lastDate: DateTime(lastYear, 12, 31),
    );
    if (r != null && mounted) setState(() => range = r);
  }

  @override
  Widget build(BuildContext context) {
    final m = AppModel.of(context);
    if (!identical(previous, m.doc)) {
      previous = m.doc;
      indexed = journalEntries(m).map((e) => (e, e.terms(m))).toList();
    }
    final from = range == null ? null : dateKey(range!.start);
    final until = range == null ? null : dateKey(range!.end);
    final today = dateKey(DateTime.now());
    final words = search.text.toLowerCase().trim().split(RegExp(r'\s+'));
    final matches = indexed
        .where(
          (v) =>
              (area == null || v.$1.area == area) &&
              (from == null || v.$1.end(today).compareTo(from) >= 0) &&
              (until == null || v.$1.date.compareTo(until) <= 0) &&
              words.every(v.$2.contains),
        )
        .toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          sliver: SliverList.list(
            children: [
              Text(
                m.t('Historie', 'History'),
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: m.t('Suche leeren', 'Clear search'),
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(search.clear),
                        ),
                  labelText: m.t('Einträge durchsuchen', 'Search entries'),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PopupMenuButton<Area?>(
                    tooltip: m.t('Bereich filtern', 'Filter by area'),
                    itemBuilder: (c) => [
                      PopupMenuItem(
                        onTap: () => setState(() => area = null),
                        child: Text(m.t('Alle Bereiche', 'All areas')),
                      ),
                      for (final a in Area.values)
                        PopupMenuItem(value: a, child: Text(a.label(m))),
                    ],
                    onSelected: (a) => setState(() => area = a),
                    child: Chip(
                      label: Text(
                        area?.label(m) ?? m.t('Alle Bereiche', 'All areas'),
                      ),
                      avatar: const Icon(Icons.tune, size: 18),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.date_range_outlined, size: 18),
                    label: Text(
                      range == null
                          ? m.t('Zeitraum', 'Date range')
                          : '${displayDate(context, from!)} – ${displayDate(context, until!)}',
                    ),
                    onPressed: chooseRange,
                  ),
                  if (range != null)
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: m.t('Zeitraum aufheben', 'Clear date range'),
                      onPressed: () => setState(() => range = null),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                '${matches.length} ${m.t('Treffer', 'results')}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
        ),
        if (matches.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                m.t('Keine passenden Einträge.', 'No matching entries.'),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
          sliver: SliverList.builder(
            itemCount: matches.length,
            itemBuilder: (c, i) => EntryTile(matches[i].$1, withDate: true),
          ),
        ),
      ],
    );
  }
}
