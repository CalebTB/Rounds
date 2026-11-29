import 'package:flutter/foundation.dart';

import 'calendar_day.dart';
import 'clock.dart';
import 'phone_time_zone.dart';

/// Today on this phone: the day its calendar shows, and the exact moment
/// that day began. An event is upcoming until its day is over on your phone
/// (decision 9), so "from today" means from [began] for a timed event and
/// from [day] for an all-day one.
@immutable
class PhoneToday {
  const PhoneToday({required this.day, required this.began});

  /// Today as [clock] and [zone] have it now.
  factory PhoneToday.of(Clock clock, PhoneTimeZone zone) {
    final day = zone.dayOf(clock.now());
    return PhoneToday(day: day, began: zone.momentAt(day));
  }

  final CalendarDay day;

  /// The exact moment, in UTC, the phone's clock read midnight [day].
  final DateTime began;

  @override
  bool operator ==(Object other) =>
      other is PhoneToday && other.day == day && other.began == began;

  @override
  int get hashCode => Object.hash(day, began);

  @override
  String toString() => 'PhoneToday($day, began $began)';
}
