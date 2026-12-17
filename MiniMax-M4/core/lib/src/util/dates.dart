/// Kalenderdaten und Zeitstempel ohne Zeitzonenfallen.
///
/// MorphHealth speichert Kalendertage als `YYYY-MM-DD` und Uhrzeiten als
/// `HH:MM` in lokaler Wandzeit. Datumsarithmetik läuft deshalb über UTC-Mitternacht
/// und ist damit unabhängig von Sommerzeitumstellungen.
library;

/// Ein Kalendertag ohne Zeitzone.
class LocalDate implements Comparable<LocalDate> {
  const LocalDate(this.year, this.month, this.day);

  /// Erzeugt ein Datum aus den lokalen Kalenderfeldern von [dt].
  factory LocalDate.fromDateTime(DateTime dt) => LocalDate(dt.year, dt.month, dt.day);

  /// Erzeugt ein Datum aus den UTC-Kalenderfeldern von [dt].
  factory LocalDate.fromUtc(DateTime dt) => LocalDate(dt.year, dt.month, dt.day);

  /// Parst `YYYY-MM-DD`. Wirft [FormatException] bei ungültiger Eingabe.
  factory LocalDate.parse(String value) {
    final parsed = tryParse(value);
    if (parsed == null) {
      throw FormatException('Ungültiges Datum (erwartet YYYY-MM-DD): "$value"');
    }
    return parsed;
  }

  /// Parst `YYYY-MM-DD` oder gibt `null` zurück.
  static LocalDate? tryParse(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final y = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    final d = int.parse(match.group(3)!);
    if (m < 1 || m > 12) return null;
    final maxDay = DateTime.utc(y, m + 1, 0).day;
    if (d < 1 || d > maxDay) return null;
    return LocalDate(y, m, d);
  }

  final int year;
  final int month;
  final int day;

  /// `YYYY-MM-DD`.
  String toIso() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  /// UTC-Mitternacht dieses Tages – nur für Arithmetik und Vergleiche.
  DateTime get utcMidnight => DateTime.utc(year, month, day);

  /// Lokale Mitternacht dieses Tages – nur für Anzeigezwecke.
  DateTime get localMidnight => DateTime(year, month, day);

  /// Wochentag nach ISO-8601: 1 = Montag … 7 = Sonntag.
  int get weekday => utcMidnight.weekday;

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  LocalDate get firstOfMonth => LocalDate(year, month, 1);

  LocalDate get lastOfMonth => LocalDate(year, month, daysInMonth);

  /// Monatsindex für Vergleiche über Monatsgrenzen hinweg.
  int get monthIndex => year * 12 + (month - 1);

  LocalDate addDays(int days) {
    final next = utcMidnight.add(Duration(days: days));
    return LocalDate(next.year, next.month, next.day);
  }

  LocalDate addMonths(int months) {
    final target = monthIndex + months;
    final y = target ~/ 12;
    final m = target % 12 + 1;
    final maxDay = DateTime.utc(y, m + 1, 0).day;
    return LocalDate(y, m, day > maxDay ? maxDay : day);
  }

  /// Tage bis [other] (negativ, wenn [other] früher liegt).
  int differenceInDays(LocalDate other) => utcMidnight.difference(other.utcMidnight).inDays;

  bool isBefore(LocalDate other) => compareTo(other) < 0;

  bool isAfter(LocalDate other) => compareTo(other) > 0;

  bool isOnOrBefore(LocalDate other) => compareTo(other) <= 0;

  bool isOnOrAfter(LocalDate other) => compareTo(other) >= 0;

  bool isBetweenInclusive(LocalDate from, LocalDate to) =>
      isOnOrAfter(from) && isOnOrBefore(to);

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}

/// `true`, wenn [value] eine gültige Uhrzeit `HH:MM` ist.
bool isValidLocalTime(String value) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) return false;
  final h = int.parse(match.group(1)!);
  final m = int.parse(match.group(2)!);
  return h <= 23 && m <= 59;
}

/// Formatiert eine UTC-Zeit als RFC3339 mit `Z`.
String formatInstantUtc(DateTime dt) {
  final u = dt.toUtc();
  return '${u.year.toString().padLeft(4, '0')}-${u.month.toString().padLeft(2, '0')}-'
      '${u.day.toString().padLeft(2, '0')}T${u.hour.toString().padLeft(2, '0')}:'
      '${u.minute.toString().padLeft(2, '0')}:${u.second.toString().padLeft(2, '0')}Z';
}

/// Parst einen RFC3339-Zeitstempel (mit `Z` oder Offset). Gibt `null` zurück,
/// wenn das Format ungültig ist.
DateTime? tryParseInstant(String value) {
  final text = value.trim();
  final match = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[Tt ](\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,9}))?)?'
    r'(Z|z|[+-]\d{2}:?\d{2})?$',
  ).firstMatch(text);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final hour = int.parse(match.group(4)!);
  final minute = int.parse(match.group(5)!);
  final second = match.group(6) == null ? 0 : int.parse(match.group(6)!);
  final millis = match.group(7) == null
      ? 0
      : int.parse(match.group(7)!.padRight(3, '0').substring(0, 3));
  final zone = match.group(8);
  if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59 || second > 60) {
    return null;
  }
  var result = DateTime.utc(year, month, day, hour, minute, second, millis);
  if (zone != null && zone.toUpperCase() != 'Z') {
    final sign = zone.startsWith('-') ? -1 : 1;
    final digits = zone.substring(1).replaceAll(':', '');
    final offsetHours = int.parse(digits.substring(0, 2));
    final offsetMinutes = int.parse(digits.substring(2, 4));
    result = result.subtract(Duration(hours: sign * offsetHours, minutes: sign * offsetMinutes));
  }
  return result;
}

/// `HH:MM` aus einer lokalen [DateTime].
String formatLocalTime(DateTime dt) =>
    '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
