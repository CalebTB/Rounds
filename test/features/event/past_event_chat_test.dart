// The chat on a past event's page (MvpEventPast; Sprint 9): until the
// server clears it, 7 days after the event, just the Chat card, which
// still opens it, with no countdown (Caleb, Dec 2: the chat's own notice
// says it); then the board's note that it was cleared, and no card.
// Today is noon on Sat, Nov 28 in Central.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/config/group_limits.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/event/event_chat_card.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import 'event_test_kit.dart';

/// A past event at noon on [day] in Central, Alex signed in. Noon keeps
/// its day the same in every zone the tests run in.
(EventWorld, String) pastAt(CalendarDay day) {
  final world = EventWorld(alex);
  final id = world.friendsgiving(
    host: sam,
    title: 'Bonfire night',
    start: StartsAt(zone.momentAt(day, const ClockTime(12, 0))),
    placeName: 'Sam’s backyard',
  );
  return (world, id);
}

void main() {
  testWidgets('three days after the event the Chat card shows alone, with '
      'no countdown, and opens the chat', (tester) async {
    final (world, id) = pastAt(const CalendarDay(2026, 11, 25));
    world.chat.addText(id, authorId: sam.id, body: 'Thanks for coming!');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(PastEventPage)), findsOneWidget);
    // Nov 25 and 7 days is Dec 2: 4 days from today, which the chat's own
    // notice says, not the page.
    expect(onEvent(find.text(strings.chatClearsIn(4))), findsNothing);
    expect(onEvent(find.textContaining('Chat clears')), findsNothing);
    expect(
      onEvent(find.text(strings.chatCardLast('Sam', 'Thanks for coming!'))),
      findsOneWidget,
    );
    expect(onEvent(find.textContaining('was cleared')), findsNothing);

    await tester.ensureVisible(onEvent(find.byType(EventChatCard)));
    await tester.tap(onEvent(find.byType(EventChatCard)));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
      ChatRoom.event(id),
    );
  });

  testWidgets('on its last day the card still shows alone', (tester) async {
    final (world, id) = pastAt(const CalendarDay(2026, 11, 21));
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.chatClearsIn(0))), findsNothing);
    expect(onEvent(find.textContaining('was cleared')), findsNothing);
    expect(onEvent(find.byType(EventChatCard)), findsOneWidget);
  });

  testWidgets('once cleared it says so as the board does, with no card', (
    tester,
  ) async {
    final (world, id) = pastAt(const CalendarDay(2026, 11, 20));
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onEvent(
        find.text(strings.pastEventChatCleared(DateTime.utc(2026, 11, 27), 7)),
      ),
      findsOneWidget,
    );
    expect(onEvent(find.byType(EventChatCard)), findsNothing);
    expect(world.chat.summaryReads, 0);
  });

  testWidgets('cleared in an earlier year, the note says the year', (
    tester,
  ) async {
    final (world, id) = pastAt(const CalendarDay(2025, 12, 20));
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onEvent(
        find.text(
          strings.pastEventChatClearedOfYear(DateTime.utc(2025, 12, 27), 7),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with Rounds+ the chat is there for a month, then the note '
      'says 30 days (photos-2)', (tester) async {
    // Oct 29 and 30 days is Nov 28, today: its last day.
    final (world, id) = pastAt(const CalendarDay(2026, 10, 29));
    world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onEvent(find.byType(EventChatCard)), findsOneWidget);
    expect(onEvent(find.textContaining('was cleared')), findsNothing);
  });

  testWidgets('with Rounds+, once the month is over the note says 30 days', (
    tester,
  ) async {
    final (world, id) = pastAt(const CalendarDay(2026, 10, 28));
    world.groupLimits.byGroup[world.groupId] = fakePlusGroupLimits;
    await world.pump(tester);
    await openEvent(tester, id);
    expect(
      onEvent(
        find.text(strings.pastEventChatCleared(DateTime.utc(2026, 11, 27), 30)),
      ),
      findsOneWidget,
    );
    expect(onEvent(find.byType(EventChatCard)), findsNothing);
  });

  testWidgets('the days kept come from the server', (tester) async {
    final (world, id) = pastAt(const CalendarDay(2026, 11, 25));
    world.groupLimits.byGroup[world.groupId] = const GroupLimits(
      hasPlus: false,
      anyEmoji: false,
      wishLinksMaxCount: 10,
      pollChoicesMaxCount: 6,
      pollMaxDays: 5,
      crewChat: CrewChatKeep(keepDays: 365),
      eventChat: EventChatKeep(keepDays: 2),
    );
    await world.pump(tester);
    await openEvent(tester, id);

    // Nov 25 and 2 days is Nov 27, cleared from the 28th.
    expect(
      onEvent(
        find.text(strings.pastEventChatCleared(DateTime.utc(2026, 11, 27), 2)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('when the limits can\'t be read, the card shows alone', (
    tester,
  ) async {
    final (world, id) = pastAt(const CalendarDay(2026, 11, 25));
    world.limits.error = Exception('offline');
    world.groupLimits.error = Exception('offline');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(PastEventPage)), findsOneWidget);
    expect(onEvent(find.byType(EventChatCard)), findsOneWidget);
    expect(onEvent(find.textContaining('Chat clears')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
