import 'package:flutter/foundation.dart';

/// A time of day as a clock on the wall reads it, with no day and no time
/// zone: what the time wheel picks, and what a phone's clock says at a
/// moment (`PhoneTimeZone.timeOf`).
@immutable
class ClockTime {
  /// [hour] is 0 to 23 and [minute] 0 to 59.
  const ClockTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24, 'hour is 0 to 23'),
      assert(minute >= 0 && minute < 60, 'minute is 0 to 59');

  /// The hour and minute [dateTime]'s own fields name. Give it a phone's
  /// wall-clock reading, never a moment straight from the server.
  factory ClockTime.of(DateTime dateTime) =>
      ClockTime(dateTime.hour, dateTime.minute);

  /// The start of a day.
  static const midnight = ClockTime(0, 0);

  final int hour;
  final int minute;

  @override
  bool operator ==(Object other) =>
      other is ClockTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  /// `HH:mm`, for reading in tests and logs. A screen words a time through
  /// the strings file.
  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
