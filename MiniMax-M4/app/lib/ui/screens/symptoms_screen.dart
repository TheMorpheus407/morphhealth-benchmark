import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import '../../state/app_controller.dart';
import '../format.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/entry_tiles.dart';
import '../widgets/trend_chart.dart';
import 'symptom_editor_screen.dart';

/// Symptome: Liste, Filter nach Symptom und Verlauf.
class SymptomsScreen extends StatefulWidget {
  const SymptomsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<SymptomsScreen> createState() => _SymptomsScreenState();
}

class _SymptomsScreenState extends State<SymptomsScreen> {
  String? _filter;
  int _days = 28;

  void _openEditor(BuildContext context, {SymptomEntry? entry}) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SymptomEditorScreen(
          controller: widget.controller,
          date: entry?.date ?? widget.controller.selectedDate,
          entry: entry,
        ),
      ),
    );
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
    final service = controller.app.symptoms;
    final accent = MorphHealthTheme.areaColor(Area.symptoms, theme.brightness);
    final knownNames = service.knownNames();
    final filter = _filter != null && knownNames.contains(_filter) ? _filter : null;
    final entries = filter == null ? service.entries() : service.byName(filter);
    final points = filter == null
        ? const <TrendPoint>[]
        : service.trend(filter, days: _days, end: controller.today);

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate(<Widget>[
              SectionCard(
                title: l10n.symptomTitle,
                icon: Icons.healing_outlined,
                accent: accent,
                trailing: FilledButton.tonalIcon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.symptomAdd),
                  onPressed: () => _openEditor(context),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (knownNames.isNotEmpty)
                      DropdownButtonFormField<String?>(
                        initialValue: filter,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: l10n.symptomFilter),
                        items: <DropdownMenuItem<String?>>[
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(l10n.symptomFilterAll),
                          ),
                          ...knownNames.map(
                            (name) => DropdownMenuItem<String?>(
                              value: name,
                              child: Text(name),
                            ),
                          ),
                        ],
                        onChanged: (value) => setState(() => _filter = value),
                      ),
                    if (filter != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.symptomTrend(filter),
                              style: theme.textTheme.labelLarge,
                            ),
                          ),
                          SegmentedButton<int>(
                            segments: <ButtonSegment<int>>[
                              ButtonSegment<int>(
                                value: 7,
                                label: Text(l10n.trendRange7),
                              ),
                              ButtonSegment<int>(
                                value: 28,
                                label: Text(l10n.trendRange28),
                              ),
                            ],
                            selected: <int>{_days},
                            onSelectionChanged: (selection) =>
                                setState(() => _days = selection.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TrendChart(
                        points: points,
                        style: TrendChartStyle.bars,
                        color: accent,
                        semanticsLabel: l10n.trendChartLabel(
                          filter,
                          _days.toString(),
                        ),
                        valueLabel: (value) =>
                            l10n.symptomIntensityValue(value.toStringAsFixed(0)),
                        dateLabel: (date) => Fmt.dayMonth(context, date),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: <Widget>[
                  Icon(Icons.list_alt, size: 20, color: accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.symptomList,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    entries.length.toString(),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (entries.isEmpty)
                Card(child: EmptyHint(text: l10n.symptomEmpty)),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          sliver: SliverList.builder(
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: SymptomTile(
                    entry: entry,
                    showDate: true,
                    onTap: () => _openEditor(context, entry: entry),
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
