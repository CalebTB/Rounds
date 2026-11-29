// Times on the event page (decision "Times"; Done-when: "A phone set to
// Eastern shows 9 PM for an event made at 8 PM Central"): a timed event
// reads in the phone's own zone, its day the phone's date; a day with no
// time reads the same date everywhere. The start only (decision 1), and
// the time as the phone's clock is set, 12-hour or 24-hour.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/fake_time_zone.dart';
import 'event_test_kit.dart';

void main() {
  /// An event made on a phone in Central for 8 PM on Thu, Dec 3.
  final eightInCentral = StartsAt(
    FakeTimeZone.central.momentAt(
      const CalendarDay(2026, 12, 3),
      const ClockTime(20, 0),
    ),
  );

  testWidgets('made for 8 PM Central, it reads 8 PM in Central', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(start: eightInCentral);
    await world.pump(tester, timeZone: FakeTimeZone.central);
    await openEvent(tester, id);
    expect(onEvent(find.text('Thu, Dec 3 · 8 PM')), findsOneWidget);
  });

  testWidgets('…and 9 PM on a phone in Eastern', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(start: eightInCentral);
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEvent(tester, id);
    expect(onEvent(find.text('Thu, Dec 3 · 9 PM')), findsOneWidget);
    expect(onEvent(find.textContaining('8 PM')), findsNothing);
  });

  testWidgets('late in Central is the next day in Eastern: the day follows '
      'the phone', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      start: StartsAt(
        FakeTimeZone.central.momentAt(
          const CalendarDay(2026, 12, 3),
          const ClockTime(23, 30),
        ),
      ),
    );
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEvent(tester, id);
    expect(onEvent(find.text('Fri, Dec 4 · 12:30 AM')), findsOneWidget);
  });

  for (final phone in [FakeTimeZone.central, FakeTimeZone.eastern]) {
    testWidgets('a day with no time reads the same date in '
        '${phone == FakeTimeZone.central ? 'Central' : 'Eastern'}', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving(
        start: const StartsOn(CalendarDay(2026, 12, 3)),
      );
      await world.pump(tester, timeZone: phone);
      await openEvent(tester, id);
      expect(onEvent(find.text('Thu, Dec 3')), findsOneWidget);
    });
  }

  testWidgets('past the hour it reads the minutes', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 11, 28), const ClockTime(17, 30)),
      ),
    );
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.text('Sat, Nov 28 · 5:30 PM')), findsOneWidget);
  });

  testWidgets('on a phone set to 24-hour time it reads 24-hour time', (
    tester,
  ) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    final world = EventWorld(alex);
    final id = world.friendsgiving(start: eightInCentral);
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEvent(tester, id);
    expect(onEvent(find.text('Thu, Dec 3 · 21:00')), findsOneWidget);
  });

  testWidgets('the host\'s menu has the day on the phone\'s calendar', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving(
      start: StartsAt(
        FakeTimeZone.central.momentAt(
          const CalendarDay(2026, 12, 3),
          const ClockTime(23, 30),
        ),
      ),
    );
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEvent(tester, id);
    await tester.tap(moreButton);
    await tester.pumpAndSettle();
    expect(find.text('Fri, Dec 4 · You’re hosting'), findsOneWidget);
  });
}
