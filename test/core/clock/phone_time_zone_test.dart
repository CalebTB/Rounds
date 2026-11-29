// The phone's own time zone (decision "Times", Nov 26): the system one
// round-trips a day and time through an exact moment in whatever zone the
// phone is in, by that date's rules, and the fixed zones the tests use for
// Central and Eastern do the same sums.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/phone_today.dart';

import '../../features/crew/time_zone.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';

/// US Central and Eastern with their daylight-saving rules, as POSIX writes
/// them: the second Sunday of March to the first Sunday of November.
const _central = 'CST6CDT,M3.2.0,M11.1.0';
const _eastern = 'EST5EDT,M3.2.0,M11.1.0';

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

void _expectRoundTrips(PhoneTimeZone zone) {
  for (final day in _everyDayOf2026()) {
    for (final time in _times) {
      final moment = zone.momentAt(day, time);
      expect(moment.isUtc, isTrue);
      expect(zone.dayOf(moment), day, reason: '$day $time');
      expect(zone.timeOf(moment), time, reason: '$day $time');
    }
  }
}

void main() {
  group('the system zone', () {
    const zone = SystemTimeZone();

    test('round-trips every day of the year in this machine\'s zone', () {
      _expectRoundTrips(zone);
    });

    test('reads the phone\'s own clock', () {
      final moment = DateTime.utc(2026, 12, 6, 2);
      final local = moment.toLocal();
      expect(zone.wallClock(moment), local);
      expect(
        zone.momentAt(
          CalendarDay.of(local),
          ClockTime(local.hour, local.minute),
        ),
        moment,
      );
    });

    group('with the phone set to a US zone', () {
      test('8 PM Central on Dec 5 is 02:00Z on Dec 6, and 8 PM on Jul 4 '
          'is 01:00Z, by daylight saving', () {
        useTimeZone(_central);
        expect(
          zone.momentAt(const CalendarDay(2026, 12, 5), const ClockTime(20, 0)),
          DateTime.utc(2026, 12, 6, 2),
        );
        expect(
          zone.momentAt(const CalendarDay(2026, 7, 4), const ClockTime(20, 0)),
          DateTime.utc(2026, 7, 5, 1),
        );
        _expectRoundTrips(zone);
      }, skip: !canSetTimeZone);

      test('a phone set to Eastern shows 9 PM for an event made at 8 PM '
          'Central', () {
        useTimeZone(_central);
        final made = zone.momentAt(
          const CalendarDay(2026, 12, 5),
          const ClockTime(20, 0),
        );
        useTimeZone(_eastern);
        expect(zone.dayOf(made), const CalendarDay(2026, 12, 5));
        expect(zone.timeOf(made), const ClockTime(21, 0));
        _expectRoundTrips(zone);
      }, skip: !canSetTimeZone);

      test('the day the clocks go back began on summer time', () {
        useTimeZone(_central);
        // Nov 1, 2026: midnight was still CDT, five hours behind UTC.
        final today = PhoneToday.of(
          FakeClock(DateTime.utc(2026, 11, 1, 18)),
          zone,
        );
        expect(today.day, const CalendarDay(2026, 11, 1));
        expect(today.began, DateTime.utc(2026, 11, 1, 5));
      }, skip: !canSetTimeZone);
    });
  });

  group('the fixed zones the tests use', () {
    test('8 PM Central on Dec 5 is 02:00Z on Dec 6, which is 9 PM in '
        'Eastern', () {
      final made = FakeTimeZone.central.momentAt(
        const CalendarDay(2026, 12, 5),
        const ClockTime(20, 0),
      );
      expect(made, DateTime.utc(2026, 12, 6, 2));
      expect(FakeTimeZone.eastern.dayOf(made), const CalendarDay(2026, 12, 5));
      expect(FakeTimeZone.eastern.timeOf(made), const ClockTime(21, 0));
      expect(FakeTimeZone.central.timeOf(made), const ClockTime(20, 0));
    });

    test('round-trip every day of the year', () {
      _expectRoundTrips(FakeTimeZone.central);
      _expectRoundTrips(FakeTimeZone.eastern);
    });
  });

  group('today on this phone', () {
    test('is the phone\'s own date, and began at its midnight', () {
      // 03:30Z on Nov 29 is still Nov 28 in Central, and Nov 28 in Eastern.
      final clock = FakeClock(DateTime.utc(2026, 11, 29, 3, 30));
      final central = PhoneToday.of(clock, FakeTimeZone.central);
      expect(central.day, const CalendarDay(2026, 11, 28));
      expect(central.began, DateTime.utc(2026, 11, 28, 6));

      final eastern = PhoneToday.of(clock, FakeTimeZone.eastern);
      expect(eastern.day, const CalendarDay(2026, 11, 28));
      expect(eastern.began, DateTime.utc(2026, 11, 28, 5));

      // An hour later it is past midnight in Eastern only.
      clock.current = DateTime.utc(2026, 11, 29, 5, 30);
      expect(
        PhoneToday.of(clock, FakeTimeZone.eastern).day,
        const CalendarDay(2026, 11, 29),
      );
      expect(
        PhoneToday.of(clock, FakeTimeZone.central).day,
        const CalendarDay(2026, 11, 28),
      );
    });

    test('in the system zone is the day the local clock shows', () {
      final today = PhoneToday.of(FakeClock(testToday), const SystemTimeZone());
      expect(today.day, const CalendarDay(2026, 11, 28));
      expect(today.began, DateTime(2026, 11, 28).toUtc());
    });
  });
}
