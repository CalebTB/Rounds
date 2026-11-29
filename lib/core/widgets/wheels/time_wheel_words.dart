import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' show TimeOfDay;

import 'wheel_column.dart';

/// The time wheel's rows in one language, on a phone set to 12- or
/// 24-hour time, and the words each column holds its width with. They are
/// written once, so turning the wheel hands its columns the same rows
/// again rather than writing them all anew (`WheelColumn`).
///
/// 24-hour: the hours "00" to "23". 12-hour: "12", "1" to "11", with AM
/// and PM in a column of their own. The minutes go one at a time.
class TimeWheelWords {
  TimeWheelWords({required this.locale, required this.twentyFour}) {
    final hour = DateFormat(twentyFour ? 'HH' : 'h', locale);
    final minute = DateFormat('mm', locale);
    final period = DateFormat('a', locale);
    // Any day will do: only the hour and minute are written.
    DateTime at(int hour, [int minute = 0]) =>
        DateTime(2000, 1, 1, hour, minute);
    final hourCount = twentyFour
        ? TimeOfDay.hoursPerDay
        : TimeOfDay.hoursPerPeriod;
    hours = [for (var h = 0; h < hourCount; h++) WheelRow(hour.format(at(h)))];
    minutes = [
      for (var m = 0; m < TimeOfDay.minutesPerHour; m++)
        WheelRow(minute.format(at(0, m))),
    ];
    periods = [
      WheelRow(period.format(at(0))),
      WheelRow(period.format(at(TimeOfDay.hoursPerPeriod))),
    ];
    hourHolds = [for (final row in hours) row.shown];
    minuteHolds = [for (final row in minutes) row.shown];
    periodHolds = [for (final row in periods) row.shown];
  }

  final String locale;
  final bool twentyFour;

  late final List<WheelRow> hours;
  late final List<WheelRow> minutes;

  /// AM, then PM.
  late final List<WheelRow> periods;

  late final List<String> hourHolds;
  late final List<String> minuteHolds;
  late final List<String> periodHolds;
}
