// Add to calendar in the More menu (MvpEventMenu; decision 10): it opens
// the phone's own add-event screen filled in with the event's title, its
// start and an end, where, and the note. A timed event runs for
// `calendarEventLength`; a day with no time is all day. When the screen
// can't open, a problem toast says so. A cancelled event has no More.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/calendar/calendar_entry.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/event/event_calendar_entry.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

Future<void> addToCalendar(WidgetTester tester) async {
  await tester.tap(moreButton);
  await tester.pumpAndSettle();
  await tester.tap(find.text(strings.eventMenuAddToCalendar));
  await tester.pumpAndSettle();
}

/// 5 PM on Sat, Nov 28 in Central.
final fivePm = zone.momentAt(
  const CalendarDay(2026, 11, 28),
  const ClockTime(17, 0),
);

void main() {
  testWidgets('the host\'s Add to calendar fills in the title, 5 PM to 8 '
      'PM, the place with its address, and the note', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await addToCalendar(tester);

    expect(calendarEventLength, const Duration(hours: 3));
    expect(world.calendar.added, [
      CalendarEntry(
        title: 'Friendsgiving',
        start: fivePm,
        end: fivePm.add(calendarEventLength),
        location: 'Jordan’s place, 214 Maple Street, Springfield',
        note: 'Doors at 5, food around 6.',
      ),
    ]);
  });

  testWidgets('a member\'s does too; a day with no time is all day, from '
      'the start of its day on this phone to the next', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      start: const StartsOn(CalendarDay(2026, 12, 19)),
      placeName: null,
      note: null,
    );
    await world.pump(tester);
    await openEvent(tester, id);
    await addToCalendar(tester);

    expect(world.calendar.added, [
      CalendarEntry(
        title: 'Friendsgiving',
        start: zone.momentAt(const CalendarDay(2026, 12, 19)),
        end: zone.momentAt(const CalendarDay(2026, 12, 20)),
        allDay: true,
        location: '214 Maple Street, Springfield',
      ),
    ]);
  });

  testWidgets('with no place nor address there is no location', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(placeName: null, address: null);
    await world.pump(tester);
    await openEvent(tester, id);
    await addToCalendar(tester);
    expect(world.calendar.added.single.location, isNull);
  });

  testWidgets('when the phone\'s screen can\'t open, a toast says so; Retry '
      'tries again', (tester) async {
    final world = EventWorld(alex);
    world.calendar.opens = false;
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await addToCalendar(tester);
    expect(find.text(strings.eventCalendarFailed), findsOneWidget);

    world.calendar.opens = true;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.calendar.added, hasLength(2));
    expect(find.text(strings.eventCalendarFailed), findsNothing);
  });

  testWidgets('a cancelled event has no More, so no Add to calendar', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving(cancelled: true);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(moreButton, findsNothing);
  });
}
