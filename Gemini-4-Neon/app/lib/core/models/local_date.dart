/// Immutable timezone-safe calendar date (`YYYY-MM-DD`).
///
/// All day arithmetic uses UTC date components to remain immune to local
/// daylight-saving-time transitions (23-hour / 25-hour days).
class LocalDate implements Comparable<LocalDate> {
  LocalDate(this.year, this.month, this.day) {
    final dt = DateTime.utc(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) {
      throw ArgumentError('Invalid calendar date: $year-$month-$day');
    }
  }

  factory LocalDate.fromDateTime(DateTime dt) =>
      LocalDate(dt.year, dt.month, dt.day);

  factory LocalDate.parse(String iso) {
    final trimmed = iso.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid LocalDate (expected YYYY-MM-DD): $iso');
    }
    return LocalDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  static LocalDate? tryParse(String? iso) {
    if (iso == null) return null;
    try {
      return LocalDate.parse(iso);
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  final int year;
  final int month;
  final int day;

  DateTime toUtcDateTime() => DateTime.utc(year, month, day);
  DateTime toLocalDateTime([int hour = 12, int minute = 0]) =>
      DateTime(year, month, day, hour, minute);

  /// 1 = Monday .. 7 = Sunday (ISO 8601).
  int get weekday => toUtcDateTime().weekday;

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  LocalDate addDays(int days) {
    final dt = DateTime.utc(year, month, day + days);
    return LocalDate(dt.year, dt.month, dt.day);
  }

  LocalDate subtractDays(int days) => addDays(-days);

  LocalDate addMonths(int deltaMonths) {
    final total = (year * 12 + (month - 1)) + deltaMonths;
    final targetYear = total ~/ 12;
    final targetMonth = (total % 12) + 1;
    final maxDay = DateTime.utc(targetYear, targetMonth + 1, 0).day;
    return LocalDate(targetYear, targetMonth, day > maxDay ? maxDay : day);
  }

  LocalDate firstOfMonth() => LocalDate(year, month, 1);

  LocalDate lastOfMonth() => LocalDate(year, month, daysInMonth);

  /// Signed difference in whole calendar days (`this - other`).
  int differenceInDays(LocalDate other) {
    return toUtcDateTime().difference(other.toUtcDateTime()).inDays;
  }

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;
  bool isOnOrBefore(LocalDate other) => compareTo(other) <= 0;
  bool isOnOrAfter(LocalDate other) => compareTo(other) >= 0;

  String toIsoString() {
    final y = year.toString().padLeft(4, '0');
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  int compareTo(LocalDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocalDate &&
          year == other.year &&
          month == other.month &&
          day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIsoString();
}
