// Where the Bring list card sits on the event page (MvpEvent: the RSVP,
// the Bring list, the Chat): only on an event with its bring list on, and
// never on a cancelled event or a past one (Sprint 12).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/event/bring_event_card.dart';
import 'package:rounds/features/event/event_chat_card.dart';
import 'package:rounds/features/event/event_rsvp.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/events/event_start.dart';

import 'event_test_kit.dart';

Finder get card => onEvent(find.byType(BringEventCard));

void main() {
  testWidgets('an event with its bring list on shows the card under the '
      'RSVP and above the Chat card', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(bringListOn: true);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(card, findsOneWidget);
    expect(tester.widget<BringEventCard>(card).eventId, id);
    final rsvp = tester.getBottomLeft(onEvent(find.byType(EventRsvp))).dy;
    final bring = tester.getTopLeft(card).dy;
    final chat = tester.getTopLeft(onEvent(find.byType(EventChatCard))).dy;
    expect(bring, greaterThan(rsvp));
    expect(chat, greaterThanOrEqualTo(bring));
  });

  testWidgets('an event with its bring list off has no card', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(card, findsNothing);
  });

  testWidgets('a cancelled event has no card: its list went with it', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(bringListOn: true, cancelled: true);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(card, findsNothing);
  });

  testWidgets('a past event has no card', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(
      bringListOn: true,
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 10, 17), const ClockTime(19, 0)),
      ),
    );
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.byType(PastEventPage)), findsOneWidget);
    expect(card, findsNothing);
  });
}
