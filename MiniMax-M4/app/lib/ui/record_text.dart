import 'package:flutter/material.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

import '../../l10n/app_localizations.dart';
import 'format.dart';
import 'labels.dart';

/// Lokalisierte Darstellung von Datensätzen für Listen.
abstract final class RecordText {
  static IconData icon(Record record) {
    switch (record) {
      case DiaryEntry():
        return Icons.restaurant_outlined;
      case WaterLog():
        return Icons.water_drop_outlined;
      case CaffeineLog():
        return Icons.coffee_outlined;
      case WeightEntry():
        return Icons.monitor_weight_outlined;
      case SymptomEntry():
        return Icons.healing_outlined;
      case Period():
        return Icons.event_outlined;
      case BleedingDay():
        return Icons.opacity_outlined;
      case FoodItem():
        return Icons.food_bank_outlined;
      case AppSettings():
        return Icons.settings_outlined;
      default:
        return Icons.help_outline;
    }
  }

  static String title(BuildContext context, Record record) {
    final l10n = AppLocalizations.of(context);
    switch (record) {
      case DiaryEntry():
        return record.brand == null || record.brand!.isEmpty
            ? record.foodName
            : '${record.foodName} · ${record.brand!}';
      case WaterLog():
        return l10n.historyKindWater;
      case CaffeineLog():
        return record.label ?? l10n.historyKindCaffeine;
      case WeightEntry():
        return l10n.historyKindWeight;
      case SymptomEntry():
        return record.name;
      case Period():
        return l10n.historyKindPeriod;
      case BleedingDay():
        return l10n.historyKindBleeding;
      case FoodItem():
        return record.name;
      case AppSettings():
        return l10n.settingsTitle;
      default:
        return '';
    }
  }

  static String subtitle(BuildContext context, Record record) {
    final l10n = AppLocalizations.of(context);
    switch (record) {
      case DiaryEntry():
        return <String>[
          Labels.meal(l10n, record.meal),
          '${Fmt.number(context, record.quantity, decimals: 2)} ${Labels.quantityUnit(l10n, record.unit)}',
          if (record.nutrients.isNotEmpty)
            '${Fmt.nutrient(context, Nutrient.energyKcal, record.energyKcal)} ${l10n.commonKcal}',
        ].join(' · ');
      case WaterLog():
        return '${Fmt.number(context, record.amountMl, decimals: 0)} ml';
      case CaffeineLog():
        return '${Fmt.number(context, record.amountMg, decimals: 0)} mg';
      case WeightEntry():
        return '${Fmt.number(context, record.enteredValue, decimals: 1)} ${Labels.weightUnit(l10n, record.enteredUnit)}';
      case SymptomEntry():
        return l10n.symptomIntensityLabel(record.intensity.toString());
      case Period():
        final end = record.endDate;
        return end == null
            ? '${Fmt.date(context, record.startDate)} – ${l10n.cyclePeriodOngoing}'
            : '${Fmt.date(context, record.startDate)} – ${Fmt.date(context, end)}';
      case BleedingDay():
        return Labels.flow(l10n, record.intensity);
      case FoodItem():
        return record.isCustom ? l10n.foodSourceCustom : l10n.foodSourceOff;
      case AppSettings():
        return '';
      default:
        return '';
    }
  }

  /// Datum und Uhrzeit eines Datensatzes, sofern vorhanden.
  static String? dateTime(BuildContext context, Record record) {
    LocalDate? date;
    String? time;
    switch (record) {
      case DiaryEntry():
        date = record.date;
        time = record.time;
      case WaterLog():
        date = record.date;
        time = record.time;
      case CaffeineLog():
        date = record.date;
        time = record.time;
      case WeightEntry():
        date = record.date;
        time = record.time;
      case SymptomEntry():
        date = record.date;
        time = record.time;
      case Period():
        date = record.startDate;
      case BleedingDay():
        date = record.date;
      case FoodItem():
      case AppSettings():
        return null;
      default:
        return null;
    }
    final text = Fmt.dateWithWeekday(context, date);
    return time == null ? text : '$text · $time';
  }

  /// Notiz eines Datensatzes, sofern vorhanden.
  static String? note(Record record) {
    switch (record) {
      case DiaryEntry():
        return record.note;
      case WaterLog():
        return record.note;
      case CaffeineLog():
        return record.note;
      case WeightEntry():
        return record.note;
      case SymptomEntry():
        return record.note;
      case Period():
        return record.notes;
      case BleedingDay():
        return record.notes;
      case FoodItem():
        return record.note;
      case AppSettings():
        return null;
      default:
        return null;
    }
  }
}
