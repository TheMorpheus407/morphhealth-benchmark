import '../models/local_date.dart';

/// Abstraction for the current wall/domain clock so CLI `--now` and tests
/// run deterministically using the exact same domain code as the Android app.
abstract class AppClock {
  DateTime now();

  LocalDate today() {
    final dt = now();
    return LocalDate(dt.year, dt.month, dt.day);
  }

  String nowIsoString() => now().toUtc().toIso8601String();
}

class SystemClock extends AppClock {
  @override
  DateTime now() => DateTime.now();
}

class FixedClock extends AppClock {
  FixedClock(this._fixed);

  factory FixedClock.parse(String rfc3339) {
    final parsed = DateTime.parse(rfc3339);
    return FixedClock(parsed);
  }

  final DateTime _fixed;

  @override
  DateTime now() => _fixed;

  @override
  LocalDate today() {
    // Preserve the calendar date expressed in the provided timestamp offset
    // when constructed via RFC3339, falling back to local wall components.
    return LocalDate(_fixed.year, _fixed.month, _fixed.day);
  }
}

/// Parses an RFC3339 timestamp while preserving the wall calendar date encoded
/// in the string (e.g. `2026-09-23T00:30:00+02:00` stays `2026-09-23`).
class OffsetAwareFixedClock extends AppClock {
  OffsetAwareFixedClock._(this._instantUtc, this._wallDate, this._rawIso);

  factory OffsetAwareFixedClock.parse(String rfc3339) {
    final trimmed = rfc3339.trim();
    final match = RegExp(
      r'^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?(?:Z|[+-]\d{2}:?\d{2})$',
    ).firstMatch(trimmed);
    if (match == null) {
      throw FormatException('Invalid RFC3339 timestamp: $rfc3339');
    }
    final instant = DateTime.parse(trimmed).toUtc();
    final wallDate = LocalDate(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
    return OffsetAwareFixedClock._(instant, wallDate, trimmed);
  }

  final DateTime _instantUtc;
  final LocalDate _wallDate;
  final String _rawIso;

  @override
  DateTime now() => _instantUtc;

  @override
  LocalDate today() => _wallDate;

  @override
  String nowIsoString() => _rawIso;
}
