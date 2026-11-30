// Counts update live, without a pull down (Sprint 5's "Done when": "Going
// with 2 guests counts as 3, and shows on a second phone without a pull
// down"): Who's coming's faces and counts, the guest list and the Events
// tab's card read again when a friend answers. Each listens only while it
// shows, and the page reads the event again rather than trusting the
// change. The fake repository's live stream stands in for Realtime; the
// local-stack test proves Realtime itself.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/event/guests_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';

import 'event_test_kit.dart';

/// [finder] on the Events tab's own screen.
Finder onEventsTab(Finder finder) =>
    find.descendant(of: find.byType(EventsScreen), matching: finder);

void main() {
  testWidgets('a friend going with 2 guests shows on Who\'s coming at once, '
      'as 3', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(counts(0, 0, 7), findsOneWidget);
    expect(world.events.listening, contains(id));

    final reads = world.events.eventsAsked.length;
    world.events.answerLive(id, jordan.id, RsvpResponse.going, guests: 2);
    await tester.pumpAndSettle();
    expect(counts(3, 0, 6), findsOneWidget);
    expect(faces(tester), ['Jordan']);
    expect(moreFaces(tester), strings.avatarStackMore(2));
    expect(
      world.events.eventsAsked.length,
      greaterThan(reads),
      reason: 'it reads the event again',
    );
  });

  testWidgets('the guest list follows too, and the page under it stops '
      'listening while the list covers it', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await tester.tap(onEvent(find.text(strings.eventSeeAll)));
    await tester.pumpAndSettle();
    // The list's own; the page's let go.
    expect(world.events.listening.where((who) => who == id), hasLength(1));

    world.events.answerLive(id, riley.id, RsvpResponse.maybe);
    await tester.pumpAndSettle();
    expect(find.text('MAYBE · 1'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(GuestsScreen),
        matching: find.byType(TopBarBack),
      ),
    );
    await tester.pumpAndSettle();
    expect(world.events.listening.where((who) => who == id), hasLength(1));
    expect(counts(0, 1, 6), findsOneWidget);
  });

  testWidgets('leaving the page stops listening', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(world.events.listening, contains(id));

    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    expect(world.events.listening, isNot(contains(id)));
  });

  testWidgets('the Events tab\'s card keeps its count while the tab shows', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    expect(world.events.listening, contains('group:${world.groupId}'));
    expect(
      onEventsTab(find.textContaining(strings.eventGoingCount(1))),
      findsOneWidget,
    );

    world.events.answerLive(id, riley.id, RsvpResponse.going, guests: 1);
    await tester.pumpAndSettle();
    expect(
      onEventsTab(find.textContaining(strings.eventGoingCount(3))),
      findsOneWidget,
    );

    // Crew shows no events: nothing listens to the group's answers.
    await tester.tap(tabBarLabel(strings.tabCrew));
    await tester.pumpAndSettle();
    expect(world.events.listening, isNot(contains('group:${world.groupId}')));
  });

  testWidgets('Home listens too while it shows, and Up next keeps its count '
      '(Sprint 5)', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    expect(world.events.listening, contains('group:${world.groupId}'));
    final upNext = find.byType(UpNextCard);
    expect(
      find.descendant(
        of: upNext,
        matching: find.text(strings.eventGoingCount(1)),
      ),
      findsOneWidget,
    );

    world.events.answerLive(id, riley.id, RsvpResponse.going, guests: 1);
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: upNext,
        matching: find.text(strings.eventGoingCount(3)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with no live answers the page still refreshes when pulled '
      'down', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    // A friend answers while nothing reaches this phone.
    world.events.putAnswer(id, jordan.id, RsvpResponse.going);
    await tester.pumpAndSettle();
    expect(counts(0, 0, 7), findsOneWidget);

    await pullDown(tester);
    await tester.pumpAndSettle();
    expect(counts(1, 0, 6), findsOneWidget);
  });
}
