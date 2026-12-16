// The fake events the screen tests lean on keep the server's rules: only
// the group's members see an event or answer it, anyone in the group makes
// one, only its host changes it, a member answers for themselves only, and
// a name empty or a text over the limit is refused.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_today.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_time_zone.dart';

Matcher failsWith(EventsProblem problem) =>
    throwsA(isA<EventsFailure>().having((f) => f.problem, 'problem', problem));

final today = PhoneToday(
  day: const CalendarDay(2026, 11, 28),
  began: DateTime.utc(2026, 11, 28, 6),
);

final swap = EventDraft(
  title: 'Holiday swap',
  day: const CalendarDay(2026, 12, 5),
  time: const ClockTime(20, 0),
  secretSanta: true,
);

void main() {
  var ids = 0;
  String nextId() => 'id-${++ids}';

  final sam = testPeople[0].id;
  final jordan = testPeople[1].id;
  final alex = testPeople[2].id;

  late String caller;
  late FakeEventsRepository events;
  late String usuals;

  setUp(() {
    caller = sam;
    final crew = FakeCrewRepository(caller: () => caller);
    usuals = crew.addGroup(name: 'The Usuals', members: [sam, jordan]);
    crew.addGroup(name: 'Others', members: [alex]);
    events = FakeEventsRepository.forCrew(crew, caller: () => caller);
  });

  test('anyone in the group makes an event, stored as the moment the '
      'phone\'s day and time name', () async {
    caller = jordan;
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );

    final detail = await events.event(id);
    expect(detail.event.creatorId, jordan);
    expect(detail.event.start, StartsAt(DateTime.utc(2026, 12, 6, 2)));
    expect(detail.event.secretSanta, isTrue);
    expect(await events.hasAnyEvent(usuals), isTrue);
    expect(events.created.single.draft, swap);
  });

  test('only a member makes, reads or finds an event', () async {
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );
    caller = alex;

    await expectLater(
      events.create(
        usuals,
        swap,
        zone: FakeTimeZone.central,
        eventId: nextId(),
      ),
      failsWith(EventsProblem.notAMember),
    );
    await expectLater(events.event(id), failsWith(EventsProblem.notFound));
    expect(await events.upcoming(usuals, today.began), isEmpty);
    expect(await events.hasAnyEvent(usuals), isFalse);
  });

  test('only the host changes it', () async {
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );
    final moved = EventDraft(
      title: 'Holiday swap',
      day: const CalendarDay(2026, 12, 6),
    );

    caller = jordan;
    await expectLater(
      events.update(id, moved, zone: FakeTimeZone.central),
      failsWith(EventsProblem.notFound),
    );
    caller = alex;
    await expectLater(
      events.update(id, moved, zone: FakeTimeZone.central),
      failsWith(EventsProblem.notFound),
    );

    caller = sam;
    await events.update(id, moved, zone: FakeTimeZone.central);
    final event = events.eventWith(id)!;
    expect(event.start, const StartsOn(CalendarDay(2026, 12, 6)));
    expect(event.secretSanta, isFalse);
    expect(event.creatorId, sam);
  });

  test('a member answers for themselves, and can change it', () async {
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );

    await events.answer(id, personId: sam, response: RsvpResponse.going);
    caller = jordan;
    await events.answer(id, personId: jordan, response: RsvpResponse.no);
    await events.answer(id, personId: jordan, response: RsvpResponse.maybe);
    expect(events.answersTo(id), {
      sam: RsvpResponse.going,
      jordan: RsvpResponse.maybe,
    });

    await expectLater(
      events.answer(id, personId: sam, response: RsvpResponse.no),
      failsWith(EventsProblem.notFound),
    );
    caller = alex;
    await expectLater(
      events.answer(id, personId: alex, response: RsvpResponse.going),
      failsWith(EventsProblem.notFound),
    );
  });

  test('a name empty once trimmed, or a text over the limit, is refused, '
      'counted in code points', () async {
    await expectLater(
      events.create(
        usuals,
        EventDraft(title: '  ', day: const CalendarDay(2026, 12, 5)),
        zone: FakeTimeZone.central,
        eventId: nextId(),
      ),
      failsWith(EventsProblem.refused),
    );
    // 60 code points is the limit, though each emoji is two UTF-16 units.
    final sixtyEmoji = '🎁' * 60;
    await events.create(
      usuals,
      EventDraft(title: sixtyEmoji, day: const CalendarDay(2026, 12, 5)),
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );
    await expectLater(
      events.create(
        usuals,
        EventDraft(
          title: 'Swap',
          day: const CalendarDay(2026, 12, 5),
          address: 'a' * 201,
        ),
        zone: FakeTimeZone.central,
        eventId: nextId(),
      ),
      failsWith(EventsProblem.refused),
    );
  });

  test('the same id again is the same event, returned unchanged, so a '
      'retried send makes one (decision 23)', () async {
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: 'phone-picked',
    );
    expect(id, 'phone-picked');
    final again = await events.create(
      usuals,
      EventDraft(title: 'Changed', day: const CalendarDay(2026, 12, 5)),
      zone: FakeTimeZone.central,
      eventId: 'phone-picked',
    );
    expect(again, id);
    expect((await events.event(id)).event.title, swap.title);
    expect(await events.upcoming(usuals, today.began), hasLength(1));
    // Someone else's id is taken (RD008), never handed back.
    caller = jordan;
    await expectLater(
      events.create(
        usuals,
        swap,
        zone: FakeTimeZone.central,
        eventId: 'phone-picked',
      ),
      failsWith(EventsProblem.idTaken),
    );
  });

  test('nobody signed in is notFound, in every method', () async {
    final crew = FakeCrewRepository(caller: () => null);
    final signedOut = FakeEventsRepository.forCrew(crew, caller: () => null);
    for (final call in <Future<Object?> Function()>[
      () => signedOut.upcoming(usuals, today.began),
      () => signedOut.hasAnyEvent(usuals),
      () => signedOut.event('phone-picked'),
      () => signedOut.create(
        usuals,
        swap,
        zone: FakeTimeZone.central,
        eventId: 'phone-picked',
      ),
      () => signedOut.update('phone-picked', swap, zone: FakeTimeZone.central),
      () => signedOut.answer(
        'phone-picked',
        personId: sam,
        response: RsvpResponse.going,
      ),
    ]) {
      await expectLater(call(), failsWith(EventsProblem.notFound));
    }
  });

  test('a held answer waits, while the page still reads', () async {
    final id = await events.create(
      usuals,
      swap,
      zone: FakeTimeZone.central,
      eventId: nextId(),
    );
    final hold = events.answerHold = Completer<void>();

    // Sam made it, so he is Going; the held answer changes that to maybe.
    var saved = false;
    final answering = events
        .answer(id, personId: sam, response: RsvpResponse.maybe)
        .then((_) => saved = true);
    expect((await events.event(id)).answers, {sam: RsvpResponse.going});
    expect(saved, isFalse);

    hold.complete();
    await answering;
    expect(events.answersTo(id), {sam: RsvpResponse.maybe});
  });
}
