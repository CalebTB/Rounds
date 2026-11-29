import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/phone_today.dart';

/// When an event starts: an exact moment, or a day with no time (decision 1:
/// a start only, no end). Exactly one of `starts_at` and `starts_on` is set.
///
/// A screen tells the two apart with a switch:
/// `switch (event.start) { StartsAt(:final moment) => …, StartsOn(:final day) => … }`.
@immutable
sealed class EventStart {
  const EventStart();

  /// The day it falls on on this phone's calendar. For [StartsAt] that is
  /// the phone's own date, so the date tile follows the phone; for
  /// [StartsOn] it is the same day everywhere.
  CalendarDay dayIn(PhoneTimeZone zone);

  /// The time on this phone's clock, or null for a day with no time.
  ClockTime? timeIn(PhoneTimeZone zone);

  /// Whether it is still upcoming on this phone: its day isn't over yet
  /// (decision 9). An event earlier today still is; yesterday's isn't.
  bool isUpcoming(PhoneToday today);
}

/// An event with a time: the exact moment, shown in each phone's own zone.
final class StartsAt extends EventStart {
  /// [moment] is kept in UTC, so two of the same moment are equal.
  StartsAt(DateTime moment) : moment = moment.toUtc();

  final DateTime moment;

  @override
  CalendarDay dayIn(PhoneTimeZone zone) => zone.dayOf(moment);

  @override
  ClockTime? timeIn(PhoneTimeZone zone) => zone.timeOf(moment);

  @override
  bool isUpcoming(PhoneToday today) => !moment.isBefore(today.began);

  @override
  bool operator ==(Object other) => other is StartsAt && other.moment == moment;

  @override
  int get hashCode => moment.hashCode;

  @override
  String toString() => 'StartsAt(${moment.toIso8601String()})';
}

/// An event with a day and no time, the same date for everyone.
final class StartsOn extends EventStart {
  const StartsOn(this.day);

  final CalendarDay day;

  @override
  CalendarDay dayIn(PhoneTimeZone zone) => day;

  @override
  ClockTime? timeIn(PhoneTimeZone zone) => null;

  @override
  bool isUpcoming(PhoneToday today) => !day.isBefore(today.day);

  @override
  bool operator ==(Object other) => other is StartsOn && other.day == day;

  @override
  int get hashCode => day.hashCode;

  @override
  String toString() => 'StartsOn($day)';
}
