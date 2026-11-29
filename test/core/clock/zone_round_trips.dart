// The round trip every phone zone must make, the system one in whatever
// zone this process runs in and the fixed ones the tests use.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';

/// Times a clock reads every day, away from the small hours a clock change
/// skips or repeats.
const _times = [
  ClockTime.midnight,
  ClockTime(9, 5),
  ClockTime(12, 0),
  ClockTime(20, 0),
  ClockTime(23, 59),
];

/// Every day of 2026.
Iterable<CalendarDay> _everyDayOf2026() sync* {
  for (
    var day = DateTime.utc(2026);
    day.year == 2026;
    day = day.add(const Duration(days: 1))
  ) {
    yield CalendarDay.of(day);
  }
}

/// That [zone] turns each day and time of 2026 into an exact moment, in UTC,
/// and back into the same day and time.
void expectRoundTrips(PhoneTimeZone zone) {
  for (final day in _everyDayOf2026()) {
    for (final time in _times) {
      final moment = zone.momentAt(day, time);
      expect(moment.isUtc, isTrue);
      expect(zone.dayOf(moment), day, reason: '$day $time');
      expect(zone.timeOf(moment), time, reason: '$day $time');
    }
  }
}
