// The RSVP on the event page (Sprint 2; Motion 5): nothing picked until you
// answer, a pick that saves at once and can be changed (Done-when: "An
// RSVP saves at once, survives a restart, and can be changed"), your face
// and the counts moving with it, a failed save going back with a toast
// (decision 4), and an answer from another phone after a pull down. Only
// the group's active members count.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox;
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart' show AppChoice, AppIcon;
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_crew_repository.dart';
import 'event_test_kit.dart';

void main() {
  testWidgets('nothing is picked until you answer', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going, sam: RsvpResponse.maybe});
    await world.pump(tester);
    await openEvent(tester, id);

    expect(rsvp(tester).picked, isNull);
    expect(
      [for (final option in rsvp(tester).options) option.label],
      [strings.eventRsvpGoing, strings.eventRsvpMaybe, strings.eventRsvpCantGo],
    );
    expect(rsvp(tester).semanticLabel, strings.eventRsvpLabel);
    expect(counts(1, 1, 5), findsOneWidget);
  });

  testWidgets('your saved answer is picked when the page opens', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {alex: RsvpResponse.maybe});
    await world.pump(tester);
    await openEvent(tester, id);
    expect(rsvp(tester).picked, RsvpResponse.maybe);
  });

  testWidgets('your answer is plum with no check by it (MvpEvent); only '
      'Secret Santa\'s choice draws one', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {alex: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(rsvp(tester).ticks, isFalse);
    expect(
      find.descendant(
        of: onEvent(find.byType(AppChoice<RsvpResponse>)),
        matching: find.byType(AppIcon),
      ),
      findsNothing,
    );
  });

  testWidgets('Going shows at once and saves at once; you join Who\'s '
      'coming and the counts move', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {
      jordan: RsvpResponse.going,
      riley: RsvpResponse.going,
      sam: RsvpResponse.maybe,
    });
    await world.pump(tester);
    await openEvent(tester, id);
    expect(faces(tester), ['Jordan', 'Riley']);
    expect(counts(2, 1, 4), findsOneWidget);

    // Held, to see it before the save lands.
    world.events.answerHold = Completer();
    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(world.events.answered.single, (
      eventId: id,
      personId: alex.id,
      response: RsvpResponse.going,
      guests: null,
    ));
    // You lead the faces, and the counts already count you.
    await tester.pumpAndSettle();
    expect(faces(tester), ['Alex', 'Jordan', 'Riley']);
    expect(counts(3, 1, 3), findsOneWidget);

    world.events.answerHold!.complete();
    await tester.pumpAndSettle();
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.going);
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(faces(tester), ['Alex', 'Jordan', 'Riley']);
    expect(counts(3, 1, 3), findsOneWidget);
    expect(find.text(strings.eventRsvpFailed), findsNothing);
  });

  testWidgets('it can be changed: Going, then Maybe, then Can\'t go', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);

    await answer(tester, strings.eventRsvpGoing);
    expect(faces(tester), ['Alex', 'Jordan']);
    expect(counts(2, 0, 5), findsOneWidget);

    await answer(tester, strings.eventRsvpMaybe);
    expect(rsvp(tester).picked, RsvpResponse.maybe);
    expect(faces(tester), ['Jordan']);
    expect(counts(1, 1, 5), findsOneWidget);

    await answer(tester, strings.eventRsvpCantGo);
    expect(rsvp(tester).picked, RsvpResponse.no);
    expect(faces(tester), ['Jordan']);
    expect(counts(1, 0, 5), findsOneWidget);

    expect(
      [for (final saved in world.events.answered) saved.response],
      [RsvpResponse.going, RsvpResponse.maybe, RsvpResponse.no],
    );
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.no);
  });

  testWidgets('quick picks save in the order they were made', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);

    world.events.answerHold = Completer();
    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    await tester.tap(onEvent(find.text(strings.eventRsvpCantGo)));
    await tester.pump();
    expect(rsvp(tester).picked, RsvpResponse.no);

    world.events.answerHold!.complete();
    await tester.pumpAndSettle();
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.no);
    expect(rsvp(tester).picked, RsvpResponse.no);
  });

  testWidgets('it survives a restart: the app opened again shows it', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    await answer(tester, strings.eventRsvpMaybe);

    // A true restart: the app and every provider in it are thrown away,
    // so only what reached the server can come back.
    await tester.pumpWidget(const SizedBox());
    await world.pump(tester);
    await openEvent(tester, id);
    expect(rsvp(tester).picked, RsvpResponse.maybe);
  });

  testWidgets('a failed save goes back to what it was and says so in a '
      'toast; Retry sends it again', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);

    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    await answer(tester, strings.eventRsvpGoing);
    expect(rsvp(tester).picked, isNull);
    expect(faces(tester), ['Jordan']);
    expect(counts(1, 0, 6), findsOneWidget);
    expect(find.text(strings.eventRsvpFailed).hitTestable(), findsOneWidget);

    world.events.answerFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.going);
    expect(faces(tester), ['Alex', 'Jordan']);
    expect(find.text(strings.eventRsvpFailed), findsNothing);
  });

  testWidgets('a failed change goes back to the answer saved before', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {alex: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);

    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    await answer(tester, strings.eventRsvpCantGo);
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(faces(tester), ['Alex']);
    expect(find.text(strings.eventRsvpFailed), findsOneWidget);
  });

  testWidgets('a save that never answers gives up after 10 seconds and '
      'goes back', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);

    world.events.answerHold = Completer();
    await tester.tap(onEvent(find.text(strings.eventRsvpGoing)));
    await tester.pump();
    expect(rsvp(tester).picked, RsvpResponse.going);
    await tester.pump(LoadingTiming.giveUpAfter);
    await tester.pumpAndSettle();
    expect(rsvp(tester).picked, isNull);
    expect(find.text(strings.eventRsvpFailed), findsOneWidget);
    world.events.answerHold!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('an answer saved refreshes Events and Home\'s lists', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    final asked = world.events.eventsAsked.length;
    await answer(tester, strings.eventRsvpGoing);
    // The event is read again once the save lands.
    expect(world.events.eventsAsked.length, greaterThan(asked));
  });

  testWidgets('an answer given on another phone shows after a pull down', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    world.answers(id, {jordan: RsvpResponse.going});
    await world.pump(tester);
    await openEvent(tester, id);
    expect(counts(1, 0, 6), findsOneWidget);

    world.answers(id, {casey: RsvpResponse.going, alex: RsvpResponse.maybe});
    await pullDown(tester);
    await tester.pumpAndSettle();
    expect(faces(tester), ['Jordan', 'Casey']);
    expect(counts(2, 1, 4), findsOneWidget);
    // Your own answer, given on your other phone.
    expect(rsvp(tester).picked, RsvpResponse.maybe);
  });

  testWidgets('after a failed save, a pull down shows what the server has', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving();
    await world.pump(tester);
    await openEvent(tester, id);
    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    await answer(tester, strings.eventRsvpGoing);
    expect(rsvp(tester).picked, isNull);

    world.events.answerFailure = null;
    world.answers(id, {alex: RsvpResponse.maybe});
    await pullDown(tester);
    await tester.pumpAndSettle();
    expect(rsvp(tester).picked, RsvpResponse.maybe);
  });

  group('only the active members count', () {
    testWidgets('answers from people who left the group don\'t count, and '
        'their faces don\'t show', (tester) async {
      // Morgan and Taylor have left; their answers stay on the server.
      final world = EventWorld(
        alex,
        members: [sam, jordan, alex, riley, casey],
      );
      final id = world.friendsgiving();
      world.answers(id, {
        morgan: RsvpResponse.going,
        jordan: RsvpResponse.going,
        taylor: RsvpResponse.maybe,
      });
      await world.pump(tester);
      await openEvent(tester, id);
      expect(faces(tester), ['Jordan']);
      expect(counts(1, 0, 4), findsOneWidget);
    });

    testWidgets('a host who left isn\'t named', (tester) async {
      final world = EventWorld(alex, members: [sam, alex, riley]);
      final id = world.friendsgiving(host: jordan);
      await world.pump(tester);
      await openEvent(tester, id);
      expect(onEvent(find.text('Friendsgiving')), findsOneWidget);
      expect(onEvent(find.textContaining('Hosted by')), findsNothing);
      expect(onEvent(find.text(strings.eventYoureHosting)), findsNothing);
      expect(counts(0, 0, 3), findsOneWidget);
    });
  });

  group('many people', () {
    testWidgets('four faces and "+N" for the rest, yours leading once you '
        'go', (tester) async {
      final people = {
        for (var i = 0; i < 12; i++)
          'friend-$i': (firstName: 'Friend$i', birthMonth: 1, birthDay: 1),
        ...fakePeople,
      };
      final world = EventWorld(alex);
      final crew = FakeCrewRepository(
        caller: () => world.auth.current?.id,
        people: people,
        clock: world.clock,
      );
      // A group of nineteen: the seven test people and twelve friends.
      final groupId = crew.addGroup(
        name: 'The Usuals',
        members: [
          for (final person in [
            sam,
            jordan,
            alex,
            riley,
            casey,
            morgan,
            taylor,
          ])
            person.id,
          for (var i = 0; i < 12; i++) 'friend-$i',
        ],
      );
      final events = HeldEvents(
        caller: () => world.auth.current?.id,
        groupOf: crew.groupOf,
        clock: world.clock,
      );
      final id = events.addEvent(
        groupId: groupId,
        creatorId: jordan.id,
        title: 'Friendsgiving',
        start: world.events.eventWith(world.friendsgiving())!.datedStart,
      );
      for (var i = 0; i < 9; i++) {
        events.putAnswer(id, 'friend-$i', RsvpResponse.going);
      }
      await pumpApp(
        tester,
        auth: world.auth,
        crew: crew,
        events: events,
        clock: world.clock,
        timeZone: zone,
      );
      await openEvent(tester, id);
      expect(faces(tester), ['Friend0', 'Friend1', 'Friend2', 'Friend3']);
      expect(moreFaces(tester), strings.avatarStackMore(5));
      expect(counts(9, 0, 10), findsOneWidget);

      await answer(tester, strings.eventRsvpGoing);
      expect(faces(tester), [
        'Alex',
        'Friend0',
        'Friend1',
        'Friend2',
        'Friend3',
      ]);
      expect(moreFaces(tester), strings.avatarStackMore(5));
      expect(counts(10, 0, 9), findsOneWidget);
    });
  });
}
