/// Business clock. The maintenance CLI can override it with `--now` so that
/// generated timestamps and "today" are deterministic in tests.
DateTime? _override;

DateTime businessNow() => _override ?? DateTime.now();

void setBusinessNow(DateTime? value) => _override = value;
