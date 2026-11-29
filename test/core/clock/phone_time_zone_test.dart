// The phone's own time zone (decision "Times", Nov 26): the system one
// round-trips a day and time through an exact moment in whatever zone the
// phone is in, by that date's rules, and the fixed zones the tests use for
// Central and Eastern do the same sums. The system zone in Central, Eastern
// and twelve hours ahead of UTC is in system_time_zone_test.dart, one
// process per zone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/phone_today.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';
import 'zone_round_trips.dart';

void main() {
  group('the system zone', () {
    const zone = SystemTimeZone();

    test('round-trips every day of the year in this machine\'s zone', () {
      expectRoundTrips(zone);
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
      expectRoundTrips(FakeTimeZone.central);
      expectRoundTrips(FakeTimeZone.eastern);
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
