import 'package:flutter/material.dart';

import '../tracking/tracking.dart';
import 'common.dart';
import 'cycle.dart';

class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.openArea,
    required this.openDay,
    required this.openSettings,
  });

  final ValueChanged<String> openArea;
  final VoidCallback openDay;
  final VoidCallback openSettings;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final shown = state.settings['show'] as Json;
    final cards = [
      for (final area in areas)
        if (shown[area.key] == true)
          _AreaTile(
            area: area,
            description: _overviewSummary(context, state, area.key),
            onTap: () => openArea(area.key),
          ),
    ];
    return ListView(
      padding: pagePadding,
      children: [
        _DayHero(openDay: openDay, quickAdd: () => showQuickAdd(context)),
        const SizedBox(height: 24),
        SectionHeading(
          title: tr(context, 'Deine Bereiche', 'Your sections'),
          trailing: IconButton(
            onPressed: openSettings,
            tooltip: tr(context, 'Übersicht anpassen', 'Customise overview'),
            icon: const Icon(Icons.tune),
          ),
        ),
        const SizedBox(height: 8),
        if (cards.isEmpty)
          EmptyState(
            icon: Icons.tune,
            title: tr(
              context,
              'Keine Bereiche eingeblendet',
              'All sections are hidden',
            ),
            action: TextButton(
              onPressed: openSettings,
              child: Text(tr(context, 'Bereiche auswählen', 'Choose sections')),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, size) {
              const gap = 10.0;
              final width = size.maxWidth;
              final twoColumns =
                  width >= 312 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 20;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final tile in cards)
                    SizedBox(
                      width: twoColumns ? (width - gap) / 2 : width,
                      child: tile,
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

String _overviewSummary(BuildContext context, AppState state, String area) {
  final date = state.date;
  return switch (area) {
    'nutrition' => _nutritionSummary(context, state.dayNutrition(date)),
    'cycle' => switch (periodsForDay(state.doc, date, today: state.today)) {
      [] => tr(context, 'Keine Periode erfasst', 'No period recorded'),
      [final only] => switch ((only['flows'] as Json)[date]) {
        final String flow => flowName(context, flow),
        _ => tr(context, 'Periode erfasst', 'Period recorded'),
      },
      _ => tr(context, 'Perioden erfasst', 'Periods recorded'),
    },
    'weight' => _weightSummary(context, state, date),
    _ => switch (state.onDay('symptoms', date).length) {
      0 => tr(context, 'Keine Einträge', 'No entries'),
      1 => tr(context, '1 Eintrag', '1 entry'),
      final count => tr(context, '$count Einträge', '$count entries'),
    },
  };
}

String _nutritionSummary(BuildContext context, Json day) {
  final total = day['totals'] as Json;
  final kcal = total['kcal'] as num?;
  final water = day['waterMl'] as num;
  final values = [
    if (kcal != null) '${number(context, kcal, digits: 0)} kcal',
    if (water > 0)
      '${number(context, water, digits: 0)} ml ${tr(context, 'Wasser', 'water')}',
  ];
  if (values.isNotEmpty) return values.join(' · ');
  final count =
      (day['entries'] as List).length + (day['drinks'] as List).length;
  return switch (count) {
    0 => tr(context, 'Keine Einträge', 'No entries'),
    1 => tr(context, '1 Eintrag', '1 entry'),
    _ => tr(context, '$count Einträge', '$count entries'),
  };
}

String _weightSummary(BuildContext context, AppState state, String date) {
  final weights = state.onDay('weights', date);
  if (weights.isEmpty) return tr(context, 'Keine Einträge', 'No entries');
  final kg = weights.last['kg'] as num;
  final lb = state.settings['weightUnit'] == 'lb';
  return '${number(context, lb ? kg / 0.45359237 : kg)} ${lb ? 'lb' : 'kg'}';
}

class _DayHero extends StatelessWidget {
  const _DayHero({required this.openDay, required this.quickAdd});
  final VoidCallback openDay;
  final VoidCallback quickAdd;

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final title = state.date == state.today
        ? tr(context, 'Dein Tag', 'Your day')
        : tr(context, 'Tagesübersicht', 'Day overview');
    const cream = Color(0xfff3f6e8);
    const mint = Color(0xffd5e4bf);
    final media = MediaQuery.textScalerOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Material(
        color: const Color(0xff20392d),
        child: Stack(
          children: [
            const Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _Contours())),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 3, top: 9),
                          child: Text(
                            title,
                            style: Theme.of(
                              context,
                            ).textTheme.headlineLarge?.copyWith(color: cream),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: tr(context, 'Datum wählen', 'Choose date'),
                        color: mint,
                        onPressed: () async {
                          final day = await pickDay(context, state.date);
                          if (day != null) state.setDate(day);
                        },
                        icon: const Icon(
                          Icons.calendar_today_outlined,
                          size: 21,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      IconButton(
                        tooltip: tr(context, 'Vorheriger Tag', 'Previous day'),
                        onPressed: canShiftDay(state.date, -1)
                            ? () => state.setDate(shiftDay(state.date, -1))
                            : null,
                        constraints: const BoxConstraints(
                          minHeight: 48,
                          minWidth: 48,
                        ),
                        color: mint,
                        icon: const Icon(Icons.chevron_left, size: 20),
                      ),
                      Flexible(
                        child: Text(
                          displayDate(context, state.date),
                          semanticsLabel: fullDate(context, state.date),
                          style: Theme.of(
                            context,
                          ).textTheme.bodyLarge?.copyWith(color: mint),
                        ),
                      ),
                      IconButton(
                        tooltip: tr(context, 'Nächster Tag', 'Next day'),
                        onPressed: canShiftDay(state.date, 1)
                            ? () => state.setDate(shiftDay(state.date, 1))
                            : null,
                        constraints: const BoxConstraints(
                          minHeight: 48,
                          minWidth: 48,
                        ),
                        color: mint,
                        icon: const Icon(Icons.chevron_right, size: 20),
                      ),
                    ],
                  ),
                  SizedBox(height: media.scale(16) <= 20 ? 10 : 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xffd4e6b6),
                          foregroundColor: const Color(0xff21382b),
                        ),
                        onPressed: quickAdd,
                        icon: const Icon(Icons.add),
                        label: Text(tr(context, 'Erfassen', 'Log entry')),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: cream),
                        onPressed: openDay,
                        icon: const Icon(Icons.arrow_outward, size: 18),
                        label: Text(tr(context, 'Tagesdetail', 'Day details')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Contours extends CustomPainter {
  const _Contours();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0xffaabf92).withValues(alpha: .26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85;
    final focus = Offset(size.width + 4, size.height * .82);
    for (var i = 0; i < 7; i++) {
      final radius = 47.0 + 13 * i;
      canvas.save();
      canvas.translate(focus.dx, focus.dy);
      canvas.rotate(-.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: radius * 2, height: radius),
        stroke,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => false;
}

class _AreaTile extends StatelessWidget {
  const _AreaTile({
    required this.area,
    required this.description,
    required this.onTap,
  });
  final Area area;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: area.color,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21)),
      child: InkWell(
        borderRadius: BorderRadius.circular(21),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .52),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(area.icon, color: ink, size: 21),
                    ),
                  ),
                  const Icon(Icons.arrow_outward, size: 17, color: quietInk),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                area.title(context),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 3),
              Text(description, style: const TextStyle(color: quietInk)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showQuickAdd(BuildContext context) async {
  final date = AppState.of(context).date;
  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (sheet) => ListView(
      shrinkWrap: true,
      padding: EdgeInsets.fromLTRB(
        17,
        0,
        17,
        16 + MediaQuery.viewPaddingOf(sheet).bottom,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: SectionHeading(
            title: tr(sheet, 'Erfassen', 'Log entry'),
            subtitle: fullDate(sheet, date),
          ),
        ),
        for (final item in [
          ('entries', Icons.restaurant_outlined, 'Lebensmittel', 'Food'),
          ('water', Icons.water_drop_outlined, 'Wasser', 'Water'),
          ('caffeine', Icons.coffee_outlined, 'Koffein', 'Caffeine'),
          ('periods', Icons.calendar_month_outlined, 'Periode', 'Period'),
          ('weights', Icons.monitor_weight_outlined, 'Gewicht', 'Weight'),
          ('symptoms', Icons.spa_outlined, 'Symptom', 'Symptom'),
        ])
          ListTile(
            leading: Icon(item.$2),
            title: Text(tr(sheet, item.$3, item.$4)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(sheet, item.$1),
          ),
      ],
    ),
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case 'entries':
      await openFoodPicker(context, date: date);
    case 'water':
    case 'caffeine':
      await openDrinkEditor(context, date: date, kind: action);
    case 'periods':
      await openPeriodEditor(context, date: date);
    default:
      await openEntryEditor(context, kind: action, date: date);
  }
}

class DayDetailPage extends StatelessWidget {
  const DayDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppState.of(context);
    final date = state.date;
    final day = state.dayNutrition(date);
    final totals = day['totals'] as Json;
    final associated = periodsForDay(state.doc, date, today: state.today);
    final base = nutrients.take(4);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr(context, 'Tagesdetail', 'Day details')),
        actions: [
          IconButton(
            tooltip: tr(context, 'Eintrag erfassen', 'Log entry'),
            icon: const Icon(Icons.add),
            onPressed: () => showQuickAdd(context),
          ),
        ],
      ),
      body: ListView(
        padding: pagePadding.add(
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        ),
        children: [
          const DayBar(),
          const SizedBox(height: 18),
          SectionHeading(title: tr(context, 'Ernährung', 'Nutrition')),
          const SizedBox(height: 8),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Wrap(
                    spacing: 15,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      for (final nutrient in base)
                        _Metric(
                          label: tr(context, nutrient.de, nutrient.en),
                          value: _nutrientValue(
                            context,
                            totals[nutrient.key] as num?,
                            nutrient.unit,
                          ),
                        ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Wrap(
                    spacing: 22,
                    runSpacing: 10,
                    children: [
                      _Metric(
                        label: tr(context, 'Wasser', 'Water'),
                        value: '${number(context, day['waterMl'] as num)} ml',
                      ),
                      _Metric(
                        label: tr(context, 'Koffein gesamt', 'Total caffeine'),
                        value: _nutrientValue(
                          context,
                          totals['caffeine'] as num?,
                          'mg',
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ExpansionTile(
                  title: Text(
                    tr(context, 'Weitere Nährstoffe', 'More nutrients'),
                  ),
                  children: [
                    for (final nutrient in nutrients.skip(4))
                      ListTile(
                        dense: true,
                        title: Text(tr(context, nutrient.de, nutrient.en)),
                        trailing: Text(
                          _nutrientValue(
                            context,
                            totals[nutrient.key] as num?,
                            nutrient.unit,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final entry in state.onDay('entries', date))
            TrackEntryTile(kind: 'entries', entry: entry),
          for (final entry in state.onDay('drinks', date))
            TrackEntryTile(kind: 'drinks', entry: entry),
          const SizedBox(height: 16),
          SectionHeading(title: tr(context, 'Zyklus', 'Cycle')),
          const SizedBox(height: 8),
          if (associated.isEmpty)
            _DayEmpty(
              text: tr(
                context,
                'Keine Periode an diesem Tag',
                'No period on this day',
              ),
            ),
          for (final period in associated)
            PeriodTile(period: period, selectedDate: date),
          for (final (section, area) in [
            ('weights', areas[2]),
            ('symptoms', areas[3]),
          ]) ...[
            const SizedBox(height: 16),
            SectionHeading(title: area.title(context)),
            const SizedBox(height: 8),
            if (state.onDay(section, date).isEmpty)
              _DayEmpty(
                text: tr(
                  context,
                  'Keine Einträge an diesem Tag',
                  'No entries on this day',
                ),
              ),
            for (final entry in state.onDay(section, date))
              TrackEntryTile(kind: section, entry: entry),
          ],
        ],
      ),
    );
  }
}

String _nutrientValue(BuildContext context, num? value, String unit) =>
    value == null
    ? '—'
    : value > 0 && value < .01
    ? '< ${number(context, .01, digits: 2)} $unit'
    : '${number(context, value, digits: 2)} $unit';

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: quietInk),
      ),
      Text(value, style: Theme.of(context).textTheme.titleMedium),
    ],
  );
}

class _DayEmpty extends StatelessWidget {
  const _DayEmpty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(text, style: const TextStyle(color: quietInk)),
  );
}
