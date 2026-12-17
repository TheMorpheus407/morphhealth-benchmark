import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:morphhealth_core/morphhealth_core.dart';

/// Formatierung von Zahlen, Nährwerten, Daten und Dateigrößen.
abstract final class Fmt {
  static String localeOf(BuildContext context) =>
      Localizations.localeOf(context).toString();

  /// Zahl mit landesüblichem Dezimaltrennzeichen.
  static String number(
    BuildContext context,
    double value, {
    int decimals = 1,
    int minDecimals = 0,
  }) {
    final format = NumberFormat.decimalPatternDigits(
      locale: localeOf(context),
      decimalDigits: decimals,
    );
    final text = format.format(value);
    if (minDecimals == 0 || decimals == 0) return text;
    final separator = format.symbols.DECIMAL_SEP;
    final parts = text.split(separator);
    final fraction = parts.length > 1 ? parts.last : '';
    if (fraction.length >= minDecimals) return text;
    return text + separator + '0' * (minDecimals - fraction.length);
  }

  /// Zahl mit höchstens [maxDecimals] Nachkommastellen, ohne unnötige Nullen.
  static String numberTrimmed(
    BuildContext context,
    double value, {
    required int maxDecimals,
  }) {
    final format = NumberFormat.decimalPattern(localeOf(context))
      ..minimumFractionDigits = 0
      ..maximumFractionDigits = maxDecimals;
    return format.format(value);
  }

  /// Nährwert in sinnvoller Genauigkeit.
  ///
  /// Die Höchstzahl der Nachkommastellen richtet sich nach der
  /// Größenordnung. Überflüssige Nullen am Ende entfallen, damit 0 als „0“
  /// und 13,5 als „13,5“ erscheint.
  static String nutrient(BuildContext context, Nutrient nutrient, double value) {
    final magnitude = value.abs();
    final maxDecimals = switch (magnitude) {
      >= 100 => 0,
      >= 10 => 1,
      >= 1 => 2,
      >= 0.01 => 3,
      _ => 4,
    };
    return numberTrimmed(context, value, maxDecimals: maxDecimals);
  }

  /// Nährwert mit Einheit.
  static String nutrientWithUnit(
    BuildContext context,
    Nutrient nutrient,
    double value,
  ) =>
      '${Fmt.nutrient(context, nutrient, value)} ${nutrient.unit}';

  /// Datum in ausgeschriebener Form, z. B. „3. Dezember 2026“.
  static String date(BuildContext context, LocalDate date) =>
      DateFormat.yMMMMd(localeOf(context)).format(date.utcMidnight);

  /// Datum mit Wochentag.
  static String dateWithWeekday(BuildContext context, LocalDate date) =>
      DateFormat.yMMMMEEEEd(localeOf(context)).format(date.utcMidnight);

  /// Kurzes Datum, z. B. „03.12.2026“.
  static String shortDate(BuildContext context, LocalDate date) =>
      DateFormat.yMd(localeOf(context)).format(date.utcMidnight);

  /// Tag und Monat, z. B. „3. Dez.“.
  static String dayMonth(BuildContext context, LocalDate date) =>
      DateFormat.MMMd(localeOf(context)).format(date.utcMidnight);

  /// Monat und Jahr.
  static String month(BuildContext context, LocalDate date) =>
      DateFormat.yMMMM(localeOf(context)).format(date.utcMidnight);

  /// Kurzer Monatsname.
  static String monthShort(BuildContext context, LocalDate date) =>
      DateFormat.MMM(localeOf(context)).format(date.utcMidnight);

  /// Kurzer Wochentagsname; [weekday] ist 1 = Montag … 7 = Sonntag.
  static String weekdayShort(BuildContext context, int weekday) {
    final reference = DateTime.utc(2024, 1, 1).add(Duration(days: weekday - 1));
    return DateFormat.E(localeOf(context)).format(reference);
  }

  /// Dateigröße in lesbarer Form.
  static String bytes(BuildContext context, int bytes) {
    if (bytes < 1024) return '$bytes B';
    final kb = bytes / 1024;
    if (kb < 1024) return '${number(context, kb, decimals: 1)} kB';
    final mb = kb / 1024;
    return '${number(context, mb, decimals: 1)} MB';
  }

  /// Relative Tagesangabe (heute, gestern, morgen) oder das Datum.
  static String relativeDay(
    BuildContext context,
    LocalDate date,
    LocalDate today, {
    required String todayLabel,
    required String yesterdayLabel,
    required String tomorrowLabel,
  }) {
    final diff = date.differenceInDays(today);
    if (diff == 0) return todayLabel;
    if (diff == -1) return yesterdayLabel;
    if (diff == 1) return tomorrowLabel;
    return dateWithWeekday(context, date);
  }
}

/// Zahl ohne überflüssige Nachkommastellen für Eingabefelder.
String decimalInput(double value) {
  var text = value.toStringAsFixed(4);
  if (text.contains('.')) {
    text = text.replaceAll(RegExp(r'0+$'), '');
    if (text.endsWith('.')) {
      text = text.substring(0, text.length - 1);
    }
  }
  return text;
}

/// Liest eine Zahl aus einem Eingabefeld. Komma und Punkt sind erlaubt.
double? parseDecimal(String text) {
  final normalized = text.trim().replaceAll('\u00A0', '').replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  final value = double.tryParse(normalized);
  if (value == null || !value.isFinite) return null;
  return value;
}

/// Uhrzeit im Format HH:MM aus einer Tageszeit.
String formatTimeOfDay(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

/// Parst HH:MM zu einer Tageszeit.
TimeOfDay? parseTimeOfDay(String? text) {
  if (text == null) return null;
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(text.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}
