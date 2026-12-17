/// Fachliche Uhr.
///
/// Die App verwendet die Systemuhr, der Wartungszugang kann sie mit `--now`
/// für einen Prozess festlegen.
library;

abstract class Clock {
  const Clock();

  /// Aktueller Zeitpunkt in lokaler Wandzeit.
  DateTime now();

  /// Aktueller Zeitpunkt als UTC.
  DateTime nowUtc() => now().toUtc();
}

/// Systemuhr.
class SystemClock extends Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Uhr mit festem Zeitpunkt; [advance] verschiebt sie für Tests.
class FixedClock extends Clock {
  FixedClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration delta) => _now = _now.add(delta);

  void set(DateTime value) => _now = value;
}
