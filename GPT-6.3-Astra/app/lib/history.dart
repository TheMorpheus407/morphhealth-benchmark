import 'cycle.dart';
import 'food_ui.dart';
import 'ui.dart';

class History extends StatefulWidget {
  final String? area;
  const History({super.key, this.area});
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  late String? area = widget.area;
  DateTime? from, to;
  final _query = TextEditingController();
  String query = '';
  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  List? _indexed;
  bool? _en;
  late List<(Json, String)> _rows;
  void _prepare(Journal j) {
    if (identical(_indexed, j.document['entries']) && _en == j.en) return;
    _en = j.en;
    _indexed = j.document['entries'] as List;
    final order = _indexed!.asMap().map((i, e) => MapEntry(e, i));
    _rows =
        [
          for (final e in _indexed!)
            (
              e,
              [
                areaName(areaOf(e), j.en),
                e['date'],
                e['time'],
                e['name'],
                e['note'],
                e['amount'],
                e['end'],
                e['intensity'],
                if (e['kind'] == 'water') j.t('Wasser', 'Water'),
                if (e['kind'] == 'caffeine') j.t('Koffein', 'Caffeine'),
                if (e['kind'] == 'meal') ...[
                  e['food']['name'],
                  e['food']['brand'],
                  e['food']['barcode'],
                  mealName(e['meal'], j.en),
                ],
                if (e['kind'] == 'period') ...[
                  j.t('Periode', 'Period'),
                  flowName(e['flow'], j.en),
                  if (e.containsKey('flows'))
                    for (final f in (e['flows'] as Json).values)
                      flowName(f, j.en),
                ],
                if (e['kind'] == 'weight') ...[
                  weightValue(e['kg'], j),
                  e['kg'],
                ],
              ].whereType<Object>().join(' ').toLowerCase(),
            ),
        ]..sort((a, b) {
          final d = (b.$1['date'] as String).compareTo(a.$1['date']);
          if (d != 0) return d;
          final time = (b.$1['time'] as String).compareTo(a.$1['time']);
          return time != 0 ? time : order[b.$1]!.compareTo(order[a.$1]!);
        });
  }

  Future<void> bound(bool first) async {
    final d = await pickDate(
      context,
      (first ? from : to) ?? Journal.of(context).day,
    );
    if (!mounted || d == null) return;
    setState(() {
      if (first) {
        from = d;
        if (to != null && to!.isBefore(d)) to = d;
      } else {
        to = d;
        if (from != null && from!.isAfter(d)) from = d;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final j = Journal.of(context);
    final t = j.t;
    _prepare(j);
    final start = from == null ? null : iso(from!);
    final end = to == null ? null : iso(to!);
    final today = iso(DateTime.now());
    final matches = <Json>[];
    for (final (e, search) in _rows) {
      if (area != null && areaOf(e) != area) continue;
      final String last = e['kind'] == 'period' ? e['end'] ?? today : e['date'];
      if (start != null && last.compareTo(start) < 0) continue;
      if (end != null && end.compareTo(e['date']) < 0) continue;
      if (query.isNotEmpty && !search.contains(query)) continue;
      matches.add(e);
    }
    return Scaffold(
      appBar: AppBar(title: Text(t('Historie', 'History'))),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 40),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: matches.length + 1,
        itemBuilder: (context, index) {
          if (index > 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: EdgeInsets.zero,
                child: EntryTile(matches[index - 1], withDate: true),
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _query,
                onChanged: (v) =>
                    setState(() => query = v.trim().toLowerCase()),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  labelText: t('Einträge durchsuchen', 'Search entries'),
                ),
                textInputAction: TextInputAction.search,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: [
                  for (final value in [null, ...areas])
                    ChoiceChip(
                      label: Text(
                        value == null
                            ? t('Alle', 'All')
                            : areaName(value, j.en),
                      ),
                      selected: area == value,
                      onSelected: (_) => setState(() => area = value),
                      showCheckmark: false,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final first in [true, false]) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => bound(first),
                        child: Text(
                          (first ? from : to) == null
                              ? (first ? t('Von', 'From') : t('Bis', 'To'))
                              : displayDate((first ? from : to)!, j.en),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    if (first) const SizedBox(width: 8),
                  ],
                  if (from != null || to != null)
                    IconButton(
                      tooltip: t('Zeitraum löschen', 'Clear date range'),
                      onPressed: () => setState(() {
                        from = to = null;
                      }),
                      icon: const Icon(Icons.clear),
                    ),
                ],
              ),
              SectionTitle(
                t('${matches.length} Treffer', 'Results (${matches.length})'),
              ),
              if (matches.isEmpty)
                Text(
                  t('Keine passenden Einträge.', 'No matching entries.'),
                  style: const TextStyle(color: muted),
                ),
            ],
          );
        },
      ),
    );
  }
}
