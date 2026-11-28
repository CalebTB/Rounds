/// What time it is now.
///
/// Features read the time through this, never `DateTime.now()` directly, so
/// a test can set the day (`.claude/rules/tests.md`).
abstract interface class Clock {
  DateTime now();
}

/// The phone's own clock.
class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}
