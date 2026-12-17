import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../labels.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/entry_tiles.dart';
import '../widgets/nutrient_views.dart';
import 'record_navigation.dart';

/// Gemeinsames Tagesdetail: Ernährung, Wasser/Koffein, Gewicht, Periode und
/// Symptome eines Tages.
class DayDetailScreen extends StatelessWidget {
  const DayDetailScreen({
    super.key,
    required this.controller,
    required this.date,
  });

  final AppController controller;
  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final app = controller.app;
    final day = app.nutrition.day(date);
    final weight = app.weight.onDate(date);
    final period = app.cycle.periodOn(date);
    final bleeding = app.cycle.bleedingOn(date);
    final symptoms = app.symptoms.onDate(date);
    final unit = controller.settings.weightUnit;
    final hasAnything = day.entries.isNotEmpty ||
        day.water.isNotEmpty ||
        day.caffeine.isNotEmpty ||
        weight != null ||
        period != null ||
        bleeding != null ||
        symptoms.isNotEmpty;
    final brightness = theme.brightness;

    void open(Record record) => openRecordEditor(context, controller, record);

    final sections = <Widget>[
      if (!hasAnything)
        Padding(
          padding: const EdgeInsets.only(top: 32),
          child: EmptyHint(text: l10n.dayDetailNothing),
        ),
      if (day.entries.isNotEmpty) ...<Widget>[
        SectionCard(
          title: l10n.dayDetailNutrition,
          icon: Icons.restaurant_outlined,
          accent: MorphHealthTheme.areaColor(Area.nutrition, brightness),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              NutrientSummaryGrid(values: day.totals),
              const SizedBox(height: 8),
              ...day.entries.map(
                (entry) => DiaryEntryTile(
                  entry: entry,
                  onTap: () => open(entry),
                  menu: PopupMenuButton<String>(
                    tooltip: l10n.commonMenu,
                    onSelected: (value) {
                      switch (value) {
                        case 'repeat':
                          repeatDiaryEntry(
                            context,
                            controller,
                            entry,
                            date: controller.today,
                          );
                        case 'edit':
                          open(entry);
                      }
                    },
                    itemBuilder: (context) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        value: 'repeat',
                        child: Text(l10n.nutritionEntryRepeat),
                      ),
                      PopupMenuItem<String>(
                        value: 'edit',
                        child: Text(l10n.historyEditEntry),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (day.water.isNotEmpty || day.caffeine.isNotEmpty) ...<Widget>[
        SectionCard(
          title: l10n.dayDetailHydration,
          icon: Icons.water_drop_outlined,
          accent: MorphHealthTheme.areaColor(Area.nutrition, brightness),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              ...day.water.map((log) => WaterTile(log: log, onTap: () => open(log))),
              ...day.caffeine.map(
                (log) => CaffeineTile(log: log, onTap: () => open(log)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (weight != null) ...<Widget>[
        SectionCard(
          title: l10n.dayDetailWeight,
          icon: Icons.monitor_weight_outlined,
          accent: MorphHealthTheme.areaColor(Area.weight, brightness),
          child: WeightTile(
            entry: weight,
            unit: unit,
            showDate: false,
            onTap: () => open(weight),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (period != null || bleeding != null) ...<Widget>[
        SectionCard(
          title: l10n.dayDetailCycle,
          icon: Icons.event_outlined,
          accent: MorphHealthTheme.areaColor(Area.cycle, brightness),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (period != null)
                ListTile(
                  title: Text(
                    '${Fmt.date(context, period.startDate)} – ${period.endDate == null
                            ? l10n.cyclePeriodOngoing
                            : Fmt.date(context, period.endDate!)}',
                  ),
                  subtitle: Text(
                    period.isOpen
                        ? l10n.cyclePeriodOngoing
                        : l10n.cyclePeriodLength(period.lengthInDays ?? 0),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(period),
                ),
              if (bleeding != null)
                ListTile(
                  title: Text(
                    '${l10n.cycleBleeding}: ${Labels.flow(l10n, bleeding.intensity)}',
                  ),
                  subtitle: bleeding.notes == null ? null : Text(bleeding.notes!),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(bleeding),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (symptoms.isNotEmpty)
        SectionCard(
          title: l10n.dayDetailSymptoms,
          icon: Icons.healing_outlined,
          accent: MorphHealthTheme.areaColor(Area.symptoms, brightness),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: symptoms
                .map(
                  (entry) => SymptomTile(entry: entry, onTap: () => open(entry)),
                )
                .toList(growable: false),
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.dayDetailTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Text(
            Fmt.dateWithWeekday(context, date),
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...sections,
        ],
      ),
    );
  }
}
