String localDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String shiftDate(String date, int days) {
  final d = DateTime.parse(date).add(Duration(days: days));
  return localDate(d);
}

String formatFullDate(String date, {String locale = 'de'}) {
  final d = DateTime.parse(date);
  final months = const {
    'de': ['Januar', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'],
    'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  };
  final m = (months[locale] ?? months['en']!)[d.month - 1];
  return '${d.day}. $m ${d.year}';
}

/// "Wochentag, Datum" - wöchentlich (Mo).
String formatIsoDay(String date, {String locale = 'de'}) {
  final d = DateTime.parse(date);
  final wd = const ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So']; // Montag-basiert
  final wde = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  final w = locale.startsWith('de') ? wd : wde;
  return '${w[d.weekday - 1]}, ${d.day}. ${d.month}. ${d.year}';
}

int dayDiff(String a, String b) => DateTime.parse(b).difference(DateTime.parse(a)).inDays;

String todayString() => localDate(DateTime.now());

String nowTime() {
  final n = DateTime.now();
  return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
}

bool isValidDate(String date) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) return false;
  try {
    DateTime.parse(date);
    return true;
  } catch (_) {
    return false;
  }
}

String? formatEntryTime(String? time) {
  if (time == null || time.isEmpty) return null;
  return time;
}
