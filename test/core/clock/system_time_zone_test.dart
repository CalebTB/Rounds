// The system zone with the phone set to US Central, US Eastern and twelve
// hours ahead of UTC (decision "Times", Nov 26), by each date's rules,
// daylight saving included.
//
// Dart reads the zone from the process's TZ setting, and a running test
// can't safely change it: each DateTime keeps the fields it first read, so
// a moment read before the change shows the old zone's day after it. So
// each zone runs as its own process, with TZ set before it starts, and the
// file checks the zone TZ names. A plain `flutter test` skips this file
// (the `system_tz` tag in dart_test.yaml); CI's first part runs it once per
// zone below:
//   TZ='CST6CDT,M3.2.0,M11.1.0' flutter test --tags system_tz --run-skipped test/core/clock/system_time_zone_test.dart
@Tags(['system_tz'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/phone_today.dart';

import '../../support/fake_clock.dart';
import 'zone_round_trips.dart';

/// US Central and Eastern with their daylight-saving rules, as POSIX writes
/// them: the second Sunday of March to the first Sunday of November.
const _central = 'CST6CDT,M3.2.0,M11.1.0';
const _eastern = 'EST5EDT,M3.2.0,M11.1.0';

/// Twelve hours ahead of UTC, no daylight saving.
const _twelveAhead = 'NZST-12';

void main() {
  final tz = Platform.environment['TZ'];
  const zone = SystemTimeZone();

  test('runs in a zone it has checks for', () {
    expect(
      tz,
      isIn([_central, _eastern, _twelveAhead]),
      reason: 'Run with TZ set to one of the zones this file checks.',
    );
  });

  if (tz == _central) {
    group('with the phone set to US Central', () {
      test('8 PM Central on Dec 5 is 02:00Z on Dec 6, and 8 PM on Jul 4 '
          'is 01:00Z, by daylight saving', () {
        expect(
          zone.momentAt(const CalendarDay(2026, 12, 5), const ClockTime(20, 0)),
          DateTime.utc(2026, 12, 6, 2),
        );
        expect(
          zone.momentAt(const CalendarDay(2026, 7, 4), const ClockTime(20, 0)),
          DateTime.utc(2026, 7, 5, 1),
        );
        expectRoundTrips(zone);
      });

      test('the day the clocks go back began on summer time', () {
        // Nov 1, 2026: midnight was still CDT, five hours behind UTC.
        final today = PhoneToday.of(
          FakeClock(DateTime.utc(2026, 11, 1, 18)),
          zone,
        );
        expect(today.day, const CalendarDay(2026, 11, 1));
        expect(today.began, DateTime.utc(2026, 11, 1, 5));
      });
    });
  }

  if (tz == _eastern) {
    group('with the phone set to US Eastern', () {
      test('a phone set to Eastern shows 9 PM for an event made at 8 PM '
          'Central', () {
        // 8 PM Central on Dec 5, as the Central run proves the system zone
        // makes it.
        final made = DateTime.utc(2026, 12, 6, 2);
        expect(zone.dayOf(made), const CalendarDay(2026, 12, 5));
        expect(zone.timeOf(made), const ClockTime(21, 0));
        expectRoundTrips(zone);
      });
    });
  }

  if (tz == _twelveAhead) {
    group('with the phone twelve hours ahead of UTC', () {
      test('03:00Z on Sun, Dec 6 is already 3 PM that Sunday', () {
        final moment = DateTime.utc(2026, 12, 6, 3);
        expect(zone.dayOf(moment), const CalendarDay(2026, 12, 6));
        expect(zone.timeOf(moment), const ClockTime(15, 0));
        expect(
          zone.momentAt(const CalendarDay(2026, 12, 6), const ClockTime(15, 0)),
          moment,
        );
        expectRoundTrips(zone);
      });
    });
  }
}
