// The answer's state behind the RSVP: a pick shows at once, saves behind
// it in the order picks were made, puts back the last saved answer when a
// save fails, and reads Events, Home and the event again once one lands.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/event/event_answer_controller.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import 'event_test_kit.dart';

/// A container with [world]'s people and events, signed in as its person,
/// in its group, with the event page's reads listened to as the page does.
ProviderContainer containerFor(EventWorld world, String eventId) {
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(world.auth),
      crewRepositoryProvider.overrideWithValue(world.crew),
      eventsRepositoryProvider.overrideWithValue(world.events),
      clockProvider.overrideWithValue(world.clock),
      phoneTimeZoneProvider.overrideWithValue(zone),
      currentGroupIdProvider.overrideWithValue(world.groupId),
    ],
  );
  addTearDown(container.dispose);
  container
    ..listen(eventDetailProvider(eventId), (_, _) {})
    ..listen(eventAnswerProvider(eventId), (_, _) {})
    ..listen(upcomingEventsProvider(world.groupId), (_, _) {});
  return container;
}

void main() {
  late EventWorld world;
  late String id;
  late ProviderContainer container;

  EventAnswerController answers() =>
      container.read(eventAnswerProvider(id).notifier);
  PickedAnswer? picked() => container.read(eventAnswerProvider(id));
  Future<RsvpResponse?> saved() async =>
      (await container.read(eventDetailProvider(id).future)).answerOf(alex.id);

  setUp(() async {
    world = EventWorld(alex);
    id = world.friendsgiving();
    container = containerFor(world, id);
    await container.read(eventDetailProvider(id).future);
    await container.read(upcomingEventsProvider(world.groupId).future);
  });

  test('nothing of its own until a pick', () {
    expect(picked(), isNull);
  });

  test('a pick shows at once, saves, and gives way to the event read '
      'again', () async {
    world.events.answerHold = Completer();
    final pick = answers().pick(RsvpResponse.going);
    expect(picked(), const PickedAnswer(RsvpResponse.going));

    world.events.answerHold!.complete();
    expect(await pick, isTrue);
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.going);
    expect(await saved(), RsvpResponse.going);
    await pumpEventQueue();
    expect(picked(), isNull);
  });

  test('a save that lands reads Events and Home\'s list again', () async {
    final before = world.events.upcomingAsked.length;
    await answers().pick(RsvpResponse.maybe);
    await container.read(upcomingEventsProvider(world.groupId).future);
    expect(world.events.upcomingAsked.length, before + 1);
  });

  test('a failed save puts back what the server has and says so', () async {
    world.answers(id, {alex: RsvpResponse.maybe});
    container.invalidate(eventDetailProvider(id));
    await container.read(eventDetailProvider(id).future);
    world.events.answerFailure = const EventsFailure(EventsProblem.unreachable);
    expect(await answers().pick(RsvpResponse.going), isFalse);
    expect(picked(), const PickedAnswer(RsvpResponse.maybe));
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.maybe);
  });

  test('picks save one after another, so the last one picked is the last '
      'saved; only the last one decides what shows', () async {
    world.events.answerHold = Completer();
    final first = answers().pick(RsvpResponse.going);
    final second = answers().pick(RsvpResponse.no);
    expect(picked(), const PickedAnswer(RsvpResponse.no));
    world.events.answerHold!.complete();
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(
      [for (final sent in world.events.answered) sent.response],
      [RsvpResponse.going, RsvpResponse.no],
    );
    expect(world.events.answersTo(id)[alex.id], RsvpResponse.no);
    expect(await saved(), RsvpResponse.no);
  });

  test(
    'when the last of two picks fails, the first one, saved, shows',
    () async {
      final firstHold = Completer<void>();
      world.events.answerHold = firstHold;
      final first = answers().pick(RsvpResponse.going);
      final second = answers().pick(RsvpResponse.maybe);
      // The first lands, and the second waits to be sent; then the network
      // goes.
      await pumpEventQueue();
      expect(world.events.answered, hasLength(1), reason: 'the first is sent');
      final secondHold = Completer<void>();
      world.events.answerHold = secondHold;
      firstHold.complete();
      expect(await first, isTrue);
      world.events.answerFailure = const EventsFailure(
        EventsProblem.unreachable,
      );
      secondHold.complete();
      expect(await second, isFalse);
      expect(picked()?.response ?? await saved(), RsvpResponse.going);
      expect(world.events.answersTo(id)[alex.id], RsvpResponse.going);
      await pumpEventQueue();
      // Read again, the event holds the first, which shows.
      expect(await saved(), RsvpResponse.going);
    },
  );
}
