import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/l10n_ext.dart';
import '../core/date_utils.dart';
import 'shared.dart';
import 'widgets.dart';
import '../shared/models.dart';
import '../shared/cycle.dart';
import 'period_screen.dart';
import 'settings_screen.dart';
import 'history_screen.dart';
import 'day_detail_screen.dart';

class CycleScreen extends StatefulWidget {
  const CycleScreen({super.key});

  @override
  State<CycleScreen> createState() => _CycleScreenState();
}

class _CycleScreenState extends State<CycleScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    _month = DateTime.now();
  }

  String _format(int year, int month, String day) {
    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final data = store.data;
    final l10n = context.l10n;

    final today = todayString();
    final forecast = forecastCycle(data.periods, today, data.settings.locale, data.settings.cycleForecastEnabled);
    final sortedPeriods = [...data.periods]..sort((a, b) => b.start.compareTo(a.start));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('cycle.title')),
        actions: [
          IconButton(icon: const Icon(Icons.search), tooltip: l10n.t('nav.history'), onPressed: () => pushScreen(context, const HistoryScreen())),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.t('nav.settings'), onPressed: () => pushScreen(context, const SettingsScreen())),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'cycle-add',
        icon: const Icon(Icons.add),
        label: Text(l10n.t('cycle.addPeriod')),
        onPressed: () => _addPeriod(context),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 80, top: 8),
        children: [
          _forecastCard(context, forecast, l10n),
          const SizedBox(height: 12),
          _calendarCard(context, data, l10n),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Text(l10n.t('cycle.history'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (sortedPeriods.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyState(
                icon: Icons.water_drop_outlined,
                title: l10n.t('cycle.empty'),
                subtitle: l10n.t('cycle.emptyHint'),
              ),
            )
          else
            ...sortedPeriods.map((p) => _periodTile(context, p)),
        ],
      ),
    );
  }

  Widget _forecastCard(BuildContext context, CycleForecast forecast, dynamic l10n) {
    final data = context.store.data;
    final isEnabled = data.settings.cycleForecastEnabled;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_outlined, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 8),
                Text(l10n.t('cycle.forecastTitle'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            if (!isEnabled)
              InfoBox(icon: 'info', text: l10n.t('cycle.diaryOnly') + '\n' + l10n.t('cycle.diaryOnlyHint'))
            else if (forecast.status == 'too-little-data')
              InfoBox(
                icon: 'lightbulb',
                text: l10n.t('cycle.needs') + '\n' + (forecast.explanation.isNotEmpty ? forecast.explanation : ''),
              )
            else if (forecast.status == 'ok')
              _forecastOk(context, forecast, l10n)
            else
              Text(forecast.explanation, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            if (isEnabled && forecast.status == 'ok')
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l10n.t('cycle.forecastExplanation'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 0, bottom: 8),
                    child: Text(forecast.explanation, style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _forecastOk(BuildContext context, CycleForecast forecast, dynamic l10n) {
    final locale = context.store.data.settings.locale;
    final nextString = forecast.nextStart != null
        ? DateFormat('d.M.y', locale.startsWith('de') ? 'de' : 'en').format(DateTime.parse(forecast.nextStart!))
        : '—';
    final confRaw = forecast.confidence;
    final confLabel = l10n.t('cycle.confidence.$confRaw');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.t('cycle.nextPeriod') + ': ' + nextString, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF33675B))),
        if (forecast.daysUntilNext != null)
          Text(
            forecast.daysUntilNext! > 0
                ? 'in ${forecast.daysUntilNext} ${locale.startsWith('de') ? 'Tagen' : 'days'}'
                : (forecast.daysUntilNext! == 0
                    ? (locale.startsWith('de') ? 'heute' : 'today')
                    : (locale.startsWith('de') ? 'vergangen' : 'past')),
            style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        const SizedBox(height: 10),
        InfoBox(
          icon: 'info',
          text: '${l10n.t('cycle.avgCycle')}: ${forecast.avgCycleLengthDays ?? '—'} ${locale.startsWith('de') ? 'Tage' : 'days'} · ${l10n.t('cycle.avgPeriod')}: ${forecast.avgPeriodLengthDays ?? '—'} ${locale.startsWith('de') ? 'Tage' : 'days'} · ${l10n.t('cycle.samples')}: ${forecast.sampleCycles}',
        ),
        const SizedBox(height: 6),
        InfoBox(
          icon: 'lightbulb',
          text: '${l10n.t('cycle.confidence')}: $confLabel',
        ),
      ],
    );
  }

  Widget _calendarCard(BuildContext context, dynamic data, dynamic l10n) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday; // 1 = Monday
    final locale = data.settings.locale;
    final isDe = locale.startsWith('de');
    final monthTitle = DateFormat('MMMM yyyy', isDe ? 'de' : 'en').format(_month);

    final isSymptomDay = <String>{};
    for (final s in data.symptoms) {
      isSymptomDay.add(s.date);
    }
    final periodDays = <String>{};
    for (final p in data.periods) {
      final end = p.end ?? todayString();
      var day = p.start;
      while (day.compareTo(end) <= 0) {
        periodDays.add(day);
        day = shiftDate(day, 1);
        if (periodDays.length > 4000) break;
      }
    }

    final weekdayLabels = isDe
        ? ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So']
        : ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(monthTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1, 1)),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1, 1)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: weekdayLabels.map((w) => Expanded(
                child: Center(child: Text(w, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF8A9083)))),
              )).toList(),
            ),
            ...List.generate(((firstWeekday - 1 + daysInMonth) ~/ 7 + 1), (week) {
              final days = <Widget>[];
              for (var d = 0; d < 7; d++) {
                final dayIndex = week * 7 + d;
                final dayOfMonth = dayIndex - (firstWeekday - 1) + 1;
                if (dayOfMonth >= 1 && dayOfMonth <= daysInMonth) {
                  final dateStr = _format(_month.year, _month.month, dayOfMonth.toString().padLeft(2, '0'));
                  final isPeriod = periodDays.contains(dateStr);
                  final hasSymptom = isSymptomDay.contains(dateStr);
                  final isToday = dateStr == todayString();
                  days.add(Expanded(child: _calendarDay(context, dateStr, dayOfMonth, isPeriod, hasSymptom, isToday, l10n)));
                } else {
                  days.add(const Expanded(child: SizedBox(height: 40)));
                }
              }
              return Row(children: days);
            }),
            const SizedBox(height: 8),
            Row(
              children: [
                _legendDot(const Color(0xFFB5A3C7), l10n.t('cycle.periodDot')),
                const SizedBox(width: 8),
                _legendDot(const Color(0xFF6C8FB1), l10n.t('cycle.symptomsDot')),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label) => Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF8A9083))),
        ],
      );

  Widget _calendarDay(BuildContext context, String dateStr, int day, bool isPeriod, bool hasSymptom, bool isToday, dynamic l10n) {
    return GestureDetector(
      onTap: () => pushScreen(context, DayDetailScreen(date: dateStr)),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        height: 40,
        decoration: BoxDecoration(
          color: isPeriod
              ? const Color(0xFFF0E4F0)
              : isToday
                  ? Theme.of(context).colorScheme.primaryContainer
                  : null,
          borderRadius: BorderRadius.circular(12),
          border: isToday ? Border.all(color: Theme.of(context).colorScheme.primary, width: 2) : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                color: isToday ? Theme.of(context).colorScheme.onPrimaryContainer : null,
              ),
            ),
            if (isPeriod)
              const Positioned(right: 4, top: 4, child: CircleAvatar(radius: 2.5, backgroundColor: Color(0xFF8E6B9B))),
            if (hasSymptom)
              const Positioned(left: 4, bottom: 4, child: CircleAvatar(radius: 2.5, backgroundColor: Color(0xFF3E6E8F))),
          ],
        ),
      ),
    );
  }

  Widget _periodTile(BuildContext context, PeriodRecord p) {
    final l10n = context.l10n;
    final endLabel = p.end ?? l10n.t('cycle.ongoing');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Card(
        child: ListTile(
          dense: true,
          leading: Icon(Icons.water_drop_outlined, color: Theme.of(context).colorScheme.primary),
          title: Text('${p.start} – $endLabel', style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${l10n.t('cycle.${flowIntensityName(p.intensity)}')} · ${_formatDay(p.start)}${p.note != null && p.note!.isNotEmpty ? ' · ' + p.note! : ''}'),
          isThreeLine: p.note != null && p.note!.isNotEmpty,
          trailing: PopupMenuButton<String>(
            onSelected: (v) => _periodAction(context, v, p),
            itemBuilder: (ctx) => [
              PopupMenuItem(value: 'edit', child: Text(l10n.t('common.edit'))),
              PopupMenuItem(value: 'delete', child: Text(l10n.t('common.delete'), style: TextStyle(color: Theme.of(context).colorScheme.error))),
            ],
          ),
          onTap: () => _editPeriod(context, p),
        ),
      ),
    );
  }

  String _formatDay(String date) {
    final d = DateTime.parse(date);
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  void _periodAction(BuildContext context, String action, PeriodRecord p) {
    switch (action) {
      case 'edit':
        _editPeriod(context, p);
        break;
      case 'delete':
        _deletePeriod(context, p);
        break;
    }
  }

  Future<void> _addPeriod(BuildContext context) async {
    await pushScreen(context, const PeriodScreen());
    setState(() {});
  }

  Future<void> _editPeriod(BuildContext context, PeriodRecord p) async {
    await pushScreen(context, PeriodScreen(period: p));
    setState(() {});
  }

  Future<void> _deletePeriod(BuildContext context, PeriodRecord p) async {
    final l10n = context.l10n;
    final ok = await confirmDialog(
      context, title: l10n.t('cycle.deletePeriod'), message: '${l10n.t('common.delete')}: ${p.start} – ${p.end ?? 'läuft'}?', destructive: true,
    );
    if (ok == true) {
      await context.store.deletePeriod(p.id);
      showSnack(context, l10n.t('toast.periodDeleted'));
    }
  }
}
