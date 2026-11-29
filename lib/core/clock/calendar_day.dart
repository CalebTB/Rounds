import 'package:flutter/foundation.dart';

/// A day on the calendar, with no time and no time zone: an all-day event's
/// `starts_on`, which reads as the same date for everyone (decision "Times",
/// Nov 26).
///
/// Its wire form is `yyyy-MM-dd`, as Postgres writes a `date`.
@immutable
class CalendarDay implements Comparable<CalendarDay> {
  /// [month] is 1 to 12 and [day] 1 to the last day of that month.
  const CalendarDay(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12, 'month is 1 to 12'),
      assert(
        day >= 1 &&
            day <=
                (month == 2
                    ? (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
                          ? 29
                          : 28)
                    : (month == 4 || month == 6 || month == 9 || month == 11)
                    ? 30
                    : 31),
        'day is 1 to the last day of its month',
      );

  /// The day [dateTime]'s own fields name. Give it a phone's wall-clock
  /// reading (`PhoneTimeZone.wallClock`), never a moment straight from the
  /// server.
  factory CalendarDay.of(DateTime dateTime) =>
      CalendarDay(dateTime.year, dateTime.month, dateTime.day);

  /// Reads `yyyy-MM-dd`. Throws a [FormatException] for anything else, or
  /// for a day the calendar doesn't have.
  factory CalendarDay.parse(String text) {
    final match = _wire.firstMatch(text);
    if (match == null) throw FormatException('Not a yyyy-MM-dd day', text);
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final check = DateTime.utc(year, month, day);
    if (check.month != month || check.day != day) {
      throw FormatException('No such day', text);
    }
    return CalendarDay(year, month, day);
  }

  static final _wire = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// `yyyy-MM-dd`, as the server reads and writes a `date`.
  String get isoDate =>
      '${_digits(year, 4)}-${_digits(month, 2)}-${_digits(day, 2)}';

  /// Midnight UTC on this day, for formatting with intl, which reads the
  /// fields: the weekday, the month's name. It is not a moment anything
  /// happens at; never compare it with one or turn it into local time.
  DateTime toDateTime() => DateTime.utc(year, month, day);

  /// How many days from this one to [other]: 0 for the same day, 1 for the
  /// next, negative for one before.
  int daysUntil(CalendarDay other) =>
      other.toDateTime().difference(toDateTime()).inDays;

  bool isBefore(CalendarDay other) => compareTo(other) < 0;

  bool isAfter(CalendarDay other) => compareTo(other) > 0;

  @override
  int compareTo(CalendarDay other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is CalendarDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => isoDate;

  static String _digits(int value, int width) =>
      value.toString().padLeft(width, '0');
}
