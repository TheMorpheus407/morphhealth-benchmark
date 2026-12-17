import 'package:flutter/material.dart';

import '../ui/common.dart';
import 'measurements.dart';
import 'nutrition.dart';

export 'food_editors.dart' show NutrientValues;
export 'measurements.dart'
    show WeightPage, SymptomsPage, openWeightEditor, openSymptomEditor;
export 'nutrition.dart'
    show NutritionPage, openFoodPicker, openDrinkEditor, openNutritionGoals;
export 'widgets.dart' show TrackingTrend, localizedNumber;

Future<void> openEntryEditor(
  BuildContext context, {
  required String kind,
  Json? entry,
  String? date,
}) {
  return switch (kind) {
    'entries' =>
      entry == null
          ? openFoodPicker(context, date: date)
          : openConsumptionEditor(context, entry),
    'drinks' => openDrinkEditor(context, entry: entry, date: date),
    'weights' => openWeightEditor(context, entry: entry, date: date),
    'symptoms' => openSymptomEditor(context, entry: entry, date: date),
    _ => throw ArgumentError.value(kind, 'kind'),
  };
}

class TrackEntryTile extends StatelessWidget {
  const TrackEntryTile({
    super.key,
    required this.kind,
    required this.entry,
    this.showDate = false,
  });

  final String kind;
  final Json entry;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    if (kind == 'entries' || kind == 'drinks') {
      return NutritionEntryTile(kind: kind, entry: entry, showDate: showDate);
    }
    return MeasurementTile(
      section: kind,
      entry: entry,
      showDate: showDate,
      onTap: () => openEntryEditor(context, kind: kind, entry: entry),
    );
  }
}
