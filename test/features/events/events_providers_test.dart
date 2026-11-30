// The providers the event screens and Home read: the upcoming list as this
// phone has it (from the clock and the phone's zone, in the order events
// happen here, with your own answer), whether the group has any event at
// all, one event, and the pull down.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/time_zone_provider.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_time_zone.dart';

const _today = CalendarDay(2026, 11, 28);
const _yesterday = CalendarDay(2026, 11, 27);

StartsAt _central(CalendarDay day, int hour, [int minute = 0]) =>
    StartsAt(FakeTimeZone.central.momentAt(day, ClockTime(hour, minute)));

void main() {
  final sam = testPeople[0];
  final jordan = testPeople[1];
  final alex = testPeople[2];

  late FakeClock clock;
  late FakeAuth auth;
  late FakeCrewRepository crew;
  late FakeEventsRepository events;
  late String usuals;

  ProviderContainer containerIn(FakeTimeZone zone) {
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        eventsRepositoryProvider.overrideWithValue(events),
        clockProvider.overrideWithValue(clock),
        phoneTimeZoneProvider.overrideWithValue(zone),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() {
    // Noon on Nov 28 in Central.
    clock = FakeClock(
      FakeTimeZone.central.momentAt(_today, const ClockTime(12, 0)),
    );
    auth = FakeAuth.signedInAs(sam);
    crew = FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id);
    usuals = crew.groupOf(sam.id)!;
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      // The events' own zone, which ends their days.
      zone: FakeTimeZone.central,
    );
  });

  String add(String title, EventStart start, {String? host}) => events.addEvent(
    groupId: usuals,
    creatorId: host ?? sam.id,
    title: title,
    start: start,
  );

  group('upcoming', () {
    test('asks for what isn\'t over at the clock\'s now (ends_at, '
        'decision 8)', () async {
      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      await container.read(upcomingEventsProvider(usuals).future);

      expect(events.upcomingAsked.single.now, clock.now());
    });

    test('keeps an event earlier today and an all-day one today, drops '
        'yesterday\'s, and puts them in the order they happen here', () async {
      add('Swap', _central(const CalendarDay(2026, 12, 5), 20));
      add('Last night', _central(_yesterday, 23, 30));
      add('Breakfast', _central(_today, 8));
      add('Yesterday all day', const StartsOn(_yesterday));
      add('Today all day', const StartsOn(_today));

      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      final list = await container.read(upcomingEventsProvider(usuals).future);

      expect(list.map((summary) => summary.event.title), [
        'Today all day',
        'Breakfast',
        'Swap',
      ]);
    });

    // Sprint 5, decision 8 replaces Sprint 2's phone's-own-day: an event
    // is past once its day is over in its own zone (ends_at), the same on
    // every phone.
    test('on a phone in Eastern, last night\'s 11:30 PM Central has gone '
        'too, though that phone read 12:30 AM today: its day ended in '
        'Central', () async {
      add('Last night', _central(_yesterday, 23, 30));
      add('Breakfast', _central(_today, 8));

      final container = containerIn(FakeTimeZone.eastern);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      final list = await container.read(upcomingEventsProvider(usuals).future);
      expect(list.map((summary) => summary.event.title), ['Breakfast']);
    });

    test('each carries your own answer, the counts and who is going, in '
        'the order they answered', () async {
      final swap = add('Swap', _central(const CalendarDay(2026, 12, 5), 20));
      events
        ..putAnswer(swap, alex.id, RsvpResponse.going)
        ..putAnswer(swap, jordan.id, RsvpResponse.maybe)
        ..putAnswer(swap, sam.id, RsvpResponse.going)
        ..putAnswer(swap, testPeople[3].id, RsvpResponse.no);
      add('Lunch', const StartsOn(CalendarDay(2026, 12, 6)));

      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      final [swapCard, lunchCard] = await container.read(
        upcomingEventsProvider(usuals).future,
      );

      expect(swapCard.myAnswer, RsvpResponse.going);
      expect(swapCard.goingCount, 2);
      expect(swapCard.maybeCount, 1);
      expect(swapCard.noCount, 1);
      expect(swapCard.goingIds, [alex.id, sam.id]);
      expect(lunchCard.myAnswer, isNull);
      expect(lunchCard.goingIds, isEmpty);
    });

    test('a pull down shows an event a friend made since', () async {
      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      expect(
        await container.read(upcomingEventsProvider(usuals).future),
        isEmpty,
      );

      add(
        'Swap',
        _central(const CalendarDay(2026, 12, 5), 20),
        host: jordan.id,
      );
      final fresh = await container.refresh(
        upcomingEventsProvider(usuals).future,
      );
      expect(fresh.map((summary) => summary.event.title), ['Swap']);
    });

    test('a pull down after midnight drops yesterday\'s', () async {
      add('Tonight', _central(_today, 20));
      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      expect(
        await container.read(upcomingEventsProvider(usuals).future),
        hasLength(1),
      );

      clock.current = FakeTimeZone.central.momentAt(
        const CalendarDay(2026, 11, 29),
        const ClockTime(0, 5),
      );
      expect(
        await container.refresh(upcomingEventsProvider(usuals).future),
        isEmpty,
      );
    });

    test('a failed pull down throws, and what was on screen is still '
        'there', () async {
      add('Swap', _central(const CalendarDay(2026, 12, 5), 20));
      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      await container.read(upcomingEventsProvider(usuals).future);
      events.upcomingError = const EventsFailure(EventsProblem.unreachable);

      await expectLater(
        container.refresh(upcomingEventsProvider(usuals).future),
        throwsA(isA<EventsFailure>()),
      );
      final state = container.read(upcomingEventsProvider(usuals));
      expect(state.hasError, isTrue);
      expect(state.value?.single.event.title, 'Swap');
    });

    test('a failed first load has nothing to show, and is not tried again '
        'by itself', () async {
      events.upcomingError = const EventsFailure(EventsProblem.unreachable);
      final container = containerIn(FakeTimeZone.central);
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      await expectLater(
        container.read(upcomingEventsProvider(usuals).future),
        throwsA(isA<EventsFailure>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(events.upcomingAsked, hasLength(1));
      expect(container.read(upcomingEventsProvider(usuals)).hasValue, isFalse);
    });
  });

  group('hasAnyEvent', () {
    test('is false for a group with none, and true once there is one, '
        'even when every event is over', () async {
      final container = containerIn(FakeTimeZone.central);
      container.listen(hasAnyEventProvider(usuals), (_, _) {});
      container.listen(upcomingEventsProvider(usuals), (_, _) {});
      expect(await container.read(hasAnyEventProvider(usuals).future), isFalse);

      add('Last week', const StartsOn(CalendarDay(2026, 11, 21)));
      expect(
        await container.refresh(hasAnyEventProvider(usuals).future),
        isTrue,
      );
      expect(
        await container.refresh(upcomingEventsProvider(usuals).future),
        isEmpty,
      );
    });
  });

  group('one event', () {
    test('reads it with every answer', () async {
      final swap = add('Swap', _central(const CalendarDay(2026, 12, 5), 20));
      events.putAnswer(swap, jordan.id, RsvpResponse.maybe);

      final container = containerIn(FakeTimeZone.central);
      container.listen(eventDetailProvider(swap), (_, _) {});
      final detail = await container.read(eventDetailProvider(swap).future);
      expect(detail.event.title, 'Swap');
      expect(detail.answers, {jordan.id: RsvpResponse.maybe});
      expect(detail.answerOf(sam.id), isNull);
    });

    test('fails with notFound for one the signed-in person can\'t '
        'see', () async {
      final elsewhere = crew.addGroup(name: 'Others', members: ['stranger']);
      final theirs = events.addEvent(
        groupId: elsewhere,
        creatorId: 'stranger',
        title: 'Theirs',
        start: const StartsOn(_today),
      );

      final container = containerIn(FakeTimeZone.central);
      container.listen(eventDetailProvider(theirs), (_, _) {});
      await expectLater(
        container.read(eventDetailProvider(theirs).future),
        throwsA(
          isA<EventsFailure>().having(
            (failure) => failure.problem,
            'problem',
            EventsProblem.notFound,
          ),
        ),
      );
    });
  });
}
