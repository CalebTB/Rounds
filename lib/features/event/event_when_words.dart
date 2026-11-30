import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event_start.dart';

/// How an event's start reads on this phone (decision "Times"; Sprint 2,
/// decision 1: a start only, no end), from the strings file in the
/// phone's region (Sprint 1, decision 22).
///
/// A timed event reads in the phone's own zone, so one made for 8 PM
/// Central reads 9 PM on a phone in Eastern, and its day is the phone's
/// date. A day with no time reads the same date everywhere.
extension EventWhenWords on AppLocalizations {
  /// The day and the time: "Sat, Nov 28 · 5 PM", or "Sat, Nov 28" for a
  /// day with no time (MvpEvent's day and time line).
  String eventWhen(
    EventStart start,
    PhoneTimeZone zone, {
    required bool twentyFourHour,
  }) => switch (start) {
    StartsAt(:final moment) => eventDayAndTime(
      zone.wallClock(moment),
      eventClockTime(zone.wallClock(moment), twentyFourHour: twentyFourHour),
    ),
    StartsOn(:final day) => eventDay(day.toDateTime()),
  };

  /// The host's More menu's line: "Sat, Nov 28 · You're hosting", the day
  /// on this phone's calendar (MvpEventMenu).
  String eventMenuLine(EventStart start, PhoneTimeZone zone) =>
      eventMenuSubtitle(_menuDay(start, zone));

  /// A member's More menu's line: "Sat, Nov 28 · Hosted by Jordan", or the
  /// day alone once the host has left the group ([hostName] null).
  String eventMemberMenuLine(
    EventStart start,
    PhoneTimeZone zone, {
    required String? hostName,
  }) {
    final day = _menuDay(start, zone);
    return hostName == null
        ? eventMenuSubtitleDay(day)
        : eventMenuSubtitleHostedBy(day, hostName);
  }

  /// The event's day on this phone's calendar, as a reading to format.
  static DateTime _menuDay(EventStart start, PhoneTimeZone zone) =>
      switch (start) {
        StartsAt(:final moment) => zone.wallClock(moment),
        StartsOn(:final day) => day.toDateTime(),
      };

  /// A time on the phone's clock, as the phone is set: "5 PM" on the hour
  /// and "5:30 PM" past it, as the boards write times, or "17:00" on a
  /// phone set to 24-hour time, as the time wheel follows it. [reading] is
  /// a wall-clock reading (`PhoneTimeZone.wallClock`): only its fields are
  /// read.
  String eventClockTime(DateTime reading, {required bool twentyFourHour}) {
    if (twentyFourHour) return eventTime24Hour(reading);
    return reading.minute == 0
        ? eventTimeOnTheHour(reading)
        : eventTimeWithMinutes(reading);
  }
}
