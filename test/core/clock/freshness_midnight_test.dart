// The midnight timer always waits for a moment still ahead. A "today" read
// before the phone's zone changed, or a zone whose clocks jump over
// midnight, can put the next day's start in the past; the timer then waited
// zero, marked the day stale, and asked again, forever, inside one frame
// (Nov 29: it froze CI's test run). It must wait for the first day whose
// start is still to come.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/freshness.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';

import '../../support/fake_clock.dart';

/// A zone that reads the clock eleven hours behind UTC but places a day's
/// start twelve hours ahead: like a "today" read in one zone and a midnight
/// worked out in another. Its next day's start can be behind now.
class _SplitZone implements PhoneTimeZone {
  const _SplitZone();

  @override
  DateTime wallClock(DateTime moment) =>
      moment.toUtc().subtract(const Duration(hours: 11));

  @override
  DateTime momentAt(CalendarDay day, [ClockTime time = ClockTime.midnight]) =>
      DateTime.utc(
        day.year,
        day.month,
        day.day,
        time.hour,
        time.minute,
      ).subtract(const Duration(hours: 12));
}

void main() {
  testWidgets('when the next day has already begun, the timer waits for the '
      'first day still to come instead of firing over and over', (
    tester,
  ) async {
    // 10:00 UTC on Nov 29. The split zone's today is Nov 28, whose next
    // day starts at 12:00 UTC on Nov 28: already behind. The first start
    // still ahead is Nov 30's, at 12:00 UTC on Nov 29, two hours away.
    final clock = FakeClock(DateTime.utc(2026, 11, 29, 10));
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(clock),
        phoneTimeZoneProvider.overrideWithValue(const _SplitZone()),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(freshnessProvider), 0);

    await tester.pump(Duration.zero);
    expect(container.read(freshnessProvider), 0, reason: 'no zero wait');

    clock.current = clock.current.add(const Duration(hours: 1, minutes: 59));
    await tester.pump(const Duration(hours: 1, minutes: 59));
    expect(container.read(freshnessProvider), 0, reason: 'not yet');

    clock.current = clock.current.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));
    expect(container.read(freshnessProvider), 1, reason: 'once, at the start');
  });
}
