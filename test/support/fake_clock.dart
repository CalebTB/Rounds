import 'package:rounds/core/clock/clock.dart';

/// The day the app tests run on, unless a test sets its own clock: noon on
/// the phone's own clock, so the same day shows in every time zone.
final DateTime testToday = DateTime(2026, 11, 28, 12);

/// A clock the test sets. It stays at [now] until the test moves it.
class FakeClock implements Clock {
  FakeClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}
