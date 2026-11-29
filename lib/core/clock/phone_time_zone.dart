import 'calendar_day.dart';
import 'clock_time.dart';

/// The phone's own time zone (decision "Times", Nov 26): every time is
/// stored as an exact moment and shown as the phone's clock reads it, so an
/// event made for 8 PM Central reads 9 PM on a phone in Eastern.
///
/// Features turn moments into what the phone's clock says through this,
/// never `toLocal()` or the local `DateTime(...)` directly, so a test can
/// put the phone in any zone (`.claude/rules/tests.md`).
abstract interface class PhoneTimeZone {
  /// What the phone's clock reads at [moment]: a `DateTime` whose fields
  /// (year, month, day, hour, minute, weekday) are the phone's, which is
  /// what intl formats.
  ///
  /// Read its fields only. It is not the moment: never compare it with a
  /// moment, send it to the server, or turn it into local time again.
  DateTime wallClock(DateTime moment);

  /// The exact moment, in UTC, at which the phone's clock reads [time] on
  /// [day], by the zone's rules for that date, daylight saving included.
  DateTime momentAt(CalendarDay day, [ClockTime time = ClockTime.midnight]);
}

/// The day and the time of day the phone's clock reads at a moment.
extension PhoneTimeZoneReadings on PhoneTimeZone {
  /// The day on the phone's calendar at [moment].
  CalendarDay dayOf(DateTime moment) => CalendarDay.of(wallClock(moment));

  /// The time on the phone's clock at [moment].
  ClockTime timeOf(DateTime moment) => ClockTime.of(wallClock(moment));
}

/// The zone the phone is set to, read afresh each time, so a phone that
/// travels shows the times of the zone it is in now.
class SystemTimeZone implements PhoneTimeZone {
  const SystemTimeZone();

  @override
  DateTime wallClock(DateTime moment) => moment.toLocal();

  @override
  DateTime momentAt(CalendarDay day, [ClockTime time = ClockTime.midnight]) =>
      DateTime(day.year, day.month, day.day, time.hour, time.minute).toUtc();
}
