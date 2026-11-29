// Sprint 2's events and RSVPs through the app's real repository,
// SupabaseEventsRepository, on the real SupabaseClient, against the LOCAL
// Supabase stack. The repository's own tests talk to a stand-in for
// PostgREST; this proves the requests against the real one, with its real
// access rules.
//
// Done when:
//   1. "One test person creates the swap as an event with Secret Santa on,
//      and every other test person sees it after a pull down." Sam makes
//      it with the id his phone picked (decision 23), and sending it again
//      makes no second one. Jordan, Riley, Casey, Morgan and Taylor, the
//      rest of The Usuals, read it in `upcoming`, which is the read a pull
//      down makes. Alex stays outside the group, for line 5.
//   2. "A phone set to Eastern shows 9 PM for an event made at 8 PM
//      Central." Made on a phone in Central, stored as 02:00 UTC the next
//      day, read back as 9 PM on a phone in Eastern.
//   3. "An RSVP saves at once, survives a restart, and can be changed."
//      Jordan's answer, read back on a client signed in afresh, then
//      changed: one row, upserted.
//   4. "Only the person who made the event sees Edit." What Edit sends,
//      update_event, works for Sam alone.
//   5. "A test person outside the group can't read the event or its
//      replies." Alex, in no group, and the signed-out caller, read
//      nothing of it and can't answer it.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/events_flow_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It signs in as the seed's test people with the local-only password, and
// reads the address and publishable key from `supabase status`
// (test/local_stack/local_stack.dart). No key that bypasses row-level
// security.
//
// The swap's id comes from a seeded random source, so it is the same on
// every run: a second run without a reset finds the swap made and gets it
// back, as a retried send does, and Sam's edit puts the swap back as it
// was. Hand testing can break what it needs: Sam in no group or in one he
// owns, the other five in no group or in his, and Alex in no group.
// `supabase db reset` puts that back.
//
// It leaves its rows behind, and `supabase test db` expects a freshly reset
// database. So run them in this order:
//   supabase db reset && supabase test db
//   flutter test --tags local_stack --run-skipped
@Tags(['local_stack'])
library;

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/clock/phone_today.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/events/supabase_events_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/fake_clock.dart';
import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// The rest of The Usuals: everyone but Sam and Alex.
final othersInTheGroup = [
  for (final person in testPeople)
    if (person != sam && person != alex) person,
];

/// Postgres's "permission denied", which PostgREST passes on as the code.
const permissionDenied = '42501';

/// The swap's id, as Sam's phone picks it when Create opens: a version 4
/// UUID from the app's own maker, from a seeded source so every run picks
/// the same one.
final swapId = randomUuid(Random(20261219));

/// Noon on Saturday, Nov 28, 2026 in Central: when the phones ask what is
/// upcoming. The server's own clock plays no part in that read.
final centralNoon = FakeClock(
  FakeTimeZone.central.momentAt(
    const CalendarDay(2026, 11, 28),
    const ClockTime(12, 0),
  ),
);

PhoneToday todayIn(PhoneTimeZone zone) => PhoneToday.of(centralNoon, zone);

/// The swap as Sam types it on his phone in Central: Saturday, Dec 19 at
/// 8 PM at Sam's Place, Secret Santa on.
final swap = EventDraft(
  title: 'Secret Santa swap',
  day: const CalendarDay(2026, 12, 19),
  time: const ClockTime(20, 0),
  placeName: 'Sam’s Place',
  note: 'Bring one wrapped gift.',
  secretSanta: true,
);

/// 8 PM Central on Dec 19 is 02:00 UTC on Dec 20.
final swapMoment = DateTime.utc(2026, 12, 20, 2);

Matcher failsWith(EventsProblem problem) =>
    throwsA(isA<EventsFailure>().having((f) => f.problem, 'problem', problem));

Matcher refusedWith(String code) =>
    throwsA(isA<PostgrestException>().having((e) => e.code, 'code', code));

/// The swap, as Sam made it.
void expectTheSwap(Event event, {required String groupId}) {
  expect(event.id, swapId);
  expect(event.groupId, groupId);
  expect(event.creatorId, sam.id);
  expect(event.title, swap.title);
  expect(event.start, StartsAt(swapMoment));
  expect(event.placeName, swap.placeName);
  expect(event.note, swap.note);
  expect(event.secretSanta, isTrue);
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late List<LocalPerson> asOthers;
  late LocalPerson asJordan;
  late LocalPerson asAlex;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asOthers = [
      for (final person in othersInTheGroup) await stack.signInAs(person),
    ];
    asJordan = asOthers.firstWhere((each) => each.person == jordan);
    asAlex = await stack.signInAs(alex);
  });
  tearDownAll(() => stack.close());

  // Each step runs once, from whichever test needs it first, so any one
  // test can also run alone (--plain-name).

  /// [who] has a profile: kept if they have one (Sprint 1's local-stack
  /// test saves Sam's, Jordan's and Alex's), saved if not.
  Future<void> withProfile(LocalPerson who, int month, int day) async {
    if (await who.profiles.hasProfile(who.id)) return;
    await who.profiles.saveProfile(
      who.id,
      ProfileDraft(
        firstName: who.person.firstName,
        birthMonth: month,
        birthDay: day,
      ),
    );
  }

  Future<String>? theUsualsOnce;

  /// Sam starts The Usuals, or keeps the group he started, and the other
  /// five join with its code. Alex has a profile and no group.
  Future<String> theUsuals() => theUsualsOnce ??= () async {
    await withProfile(asSam, 3, 14);
    String groupId;
    try {
      groupId = await asSam.crew.startGroup('The Usuals');
    } on CrewFailure catch (failure) {
      expect(
        failure.problem,
        CrewProblem.alreadyInGroup,
        reason: 'a second run finds Sam in the group he started',
      );
      groupId = (await asSam.crew.myGroupId(sam.id))!;
    }
    final invite = await asSam.crew.invite(groupId);
    for (final (n, who) in asOthers.indexed) {
      await withProfile(who, 6 + n, 1 + n);
      expect(await who.crew.joinGroup(invite.code), groupId);
    }
    await withProfile(asAlex, 11, 30);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    return groupId;
  }();

  Future<String>? swapOnce;

  /// Sam sends the swap from his phone in Central, with the id the phone
  /// picked. Returns the group's id.
  Future<String> samSendsTheSwap() => swapOnce ??= () async {
    final groupId = await theUsuals();
    final made = await asSam.events.create(
      groupId,
      swap,
      zone: FakeTimeZone.central,
      eventId: swapId,
    );
    expect(made, swapId);
    return groupId;
  }();

  group('Sam creates the swap with Secret Santa on', () {
    test('create_event keeps the phone\'s id and stores 8 PM Central as '
        '02:00 UTC, with the Secret Santa row', () async {
      final groupId = await samSendsTheSwap();
      expectTheSwap((await asSam.events.event(swapId)).event, groupId: groupId);
      final row = await asSam.client
          .from('events')
          .select('starts_at, starts_on')
          .eq('id', swapId)
          .single();
      expect(DateTime.parse(row['starts_at'] as String), swapMoment);
      expect(row['starts_on'], isNull);
      expect(
        await asSam.client
            .from('secret_santa')
            .select('event_id')
            .eq('event_id', swapId),
        [
          {'event_id': swapId},
        ],
      );
    });

    test('sending it again with the same id, as a retry does, returns the '
        'same event, unchanged, and makes no second one', () async {
      final groupId = await samSendsTheSwap();
      final retried = await asSam.events.create(
        groupId,
        EventDraft(
          title: 'Something else',
          day: const CalendarDay(2026, 12, 24),
        ),
        zone: FakeTimeZone.central,
        eventId: swapId,
      );
      expect(retried, swapId);
      expectTheSwap((await asSam.events.event(swapId)).event, groupId: groupId);
      final swaps = await asSam.client
          .from('events')
          .select('id')
          .eq('group_id', groupId)
          .eq('title', swap.title);
      expect(swaps, hasLength(1));
    });

    test('someone else sending an event with the swap\'s id is refused as '
        'taken, and the swap stays Sam\'s', () async {
      final groupId = await samSendsTheSwap();
      await expectLater(
        asJordan.client.rpc<String>(
          'create_event',
          params: {
            'event_group_id': groupId,
            'event_title': 'Jordan’s',
            'event_starts_at': null,
            'event_starts_on': '2026-12-24',
            'event_place_name': null,
            'event_address': null,
            'event_note': null,
            'secret_santa_on': false,
            'new_event_id': swapId,
          },
        ),
        refusedWith('RD008'),
      );
      // Through the repository, it is its own problem, so the form sends
      // again with a fresh id.
      await expectLater(
        asJordan.events.create(
          groupId,
          swap,
          zone: FakeTimeZone.central,
          eventId: swapId,
        ),
        failsWith(EventsProblem.idTaken),
      );
      expectTheSwap((await asSam.events.event(swapId)).event, groupId: groupId);
    });
  });

  group('every other person in the group sees it', () {
    test('Jordan, Riley, Casey, Morgan and Taylor each read the swap in '
        'upcoming, the read a pull down makes, Secret Santa on', () async {
      final groupId = await samSendsTheSwap();
      for (final who in asOthers) {
        final name = who.person.firstName;
        final upcoming = await who.events.upcoming(
          groupId,
          todayIn(FakeTimeZone.central),
        );
        final theSwap = [
          for (final detail in upcoming)
            if (detail.event.id == swapId) detail.event,
        ];
        expect(theSwap, hasLength(1), reason: name);
        expectTheSwap(theSwap.single, groupId: groupId);
        expect(await who.events.hasAnyEvent(groupId), isTrue, reason: name);
      }
    });

    test('a phone set to Eastern reads it as 9 PM on Saturday, Dec 19; one '
        'on Central as 8 PM', () async {
      final groupId = await samSendsTheSwap();
      final upcoming = await asJordan.events.upcoming(
        groupId,
        todayIn(FakeTimeZone.eastern),
      );
      final start = upcoming
          .singleWhere((detail) => detail.event.id == swapId)
          .event
          .start;
      expect(
        start.dayIn(FakeTimeZone.eastern),
        const CalendarDay(2026, 12, 19),
      );
      expect(start.timeIn(FakeTimeZone.eastern), const ClockTime(21, 0));
      expect(start.timeIn(FakeTimeZone.central), const ClockTime(20, 0));
    });
  });

  group('Jordan\'s RSVP', () {
    test('saves at once, reads back on a client signed in afresh, and can '
        'be changed: one row, upserted', () async {
      await samSendsTheSwap();
      await asJordan.events.answer(
        swapId,
        personId: jordan.id,
        response: RsvpResponse.going,
      );
      expect(
        (await asJordan.events.event(swapId)).answers[jordan.id],
        RsvpResponse.going,
      );

      // A restart: a new client, signed in again, with nothing kept.
      final jordanAgain = await stack.signInAs(jordan);
      expect(
        (await jordanAgain.events.event(swapId)).answers[jordan.id],
        RsvpResponse.going,
      );

      await jordanAgain.events.answer(
        swapId,
        personId: jordan.id,
        response: RsvpResponse.no,
      );
      final jordansRows = await asJordan.client
          .from('rsvps')
          .select('response')
          .eq('event_id', swapId)
          .eq('user_id', jordan.id);
      expect(jordansRows, [
        {'response': 'no'},
      ]);
      // Sam reads it too: the answers are the group's.
      expect(
        (await asSam.events.event(swapId)).answers[jordan.id],
        RsvpResponse.no,
      );
    });

    test('nobody answers for someone else', () async {
      await samSendsTheSwap();
      await expectLater(
        asSam.events.answer(
          swapId,
          personId: jordan.id,
          response: RsvpResponse.maybe,
        ),
        failsWith(EventsProblem.notFound),
      );
      final answers = (await asSam.events.event(swapId)).answers;
      expect(answers[jordan.id], isNot(RsvpResponse.maybe));
    });
  });

  group('only Sam, who made it, can edit it', () {
    test('update_event from each of the other five is refused, and the '
        'swap is unchanged', () async {
      final groupId = await samSendsTheSwap();
      final moved = EventDraft(
        title: 'Moved',
        day: const CalendarDay(2026, 12, 24),
        secretSanta: false,
      );
      for (final who in asOthers) {
        await expectLater(
          who.events.update(swapId, moved, zone: FakeTimeZone.central),
          failsWith(EventsProblem.notFound),
          reason: who.person.firstName,
        );
      }
      expectTheSwap((await asSam.events.event(swapId)).event, groupId: groupId);
    });

    test(
      'Sam\'s edit saves, and saving it back puts the swap as it was',
      () async {
        final groupId = await samSendsTheSwap();
        final edited = EventDraft(
          title: 'Secret Santa swap, moved',
          day: const CalendarDay(2026, 12, 19),
          time: const ClockTime(19, 30),
          placeName: 'Sam’s Place',
          secretSanta: true,
        );
        try {
          await asSam.events.update(swapId, edited, zone: FakeTimeZone.central);
          final read = (await asJordan.events.event(swapId)).event;
          expect(read.title, edited.title);
          expect(read.start, StartsAt(DateTime.utc(2026, 12, 20, 1, 30)));
          expect(read.note, isNull);
          expect(read.secretSanta, isTrue);
        } finally {
          await asSam.events.update(swapId, swap, zone: FakeTimeZone.central);
        }
        expectTheSwap(
          (await asSam.events.event(swapId)).event,
          groupId: groupId,
        );
      },
    );
  });

  group('outside the group: Alex, with a profile and no group', () {
    test('reads nothing of the swap, its replies or its Secret Santa row, '
        'through the repository or the tables', () async {
      final groupId = await samSendsTheSwap();
      await asJordan.events.answer(
        swapId,
        personId: jordan.id,
        response: RsvpResponse.no,
      );
      expect(
        await asAlex.events.upcoming(groupId, todayIn(FakeTimeZone.central)),
        isEmpty,
      );
      expect(await asAlex.events.hasAnyEvent(groupId), isFalse);
      await expectLater(
        asAlex.events.event(swapId),
        failsWith(EventsProblem.notFound),
      );
      final db = asAlex.client;
      expect(await db.from('events').select('id, title'), isEmpty);
      expect(await db.from('events').select('id').eq('id', swapId), isEmpty);
      expect(await db.from('rsvps').select('event_id, user_id'), isEmpty);
      expect(
        await db.from('rsvps').select('response').eq('event_id', swapId),
        isEmpty,
      );
      expect(await db.from('secret_santa').select('event_id'), isEmpty);
    });

    test('can\'t answer it, edit it, or make an event in the group', () async {
      final groupId = await samSendsTheSwap();
      await expectLater(
        asAlex.events.answer(
          swapId,
          personId: alex.id,
          response: RsvpResponse.going,
        ),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        asAlex.events.update(swapId, swap, zone: FakeTimeZone.central),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        asAlex.events.create(
          groupId,
          swap,
          zone: FakeTimeZone.central,
          eventId: randomUuid(Random(1)),
        ),
        failsWith(EventsProblem.notAMember),
      );
      final answers = (await asSam.events.event(swapId)).answers;
      expect(answers.containsKey(alex.id), isFalse);
    });
  });

  group('signed out', () {
    test('the three tables are refused', () async {
      await samSendsTheSwap();
      final db = stack.signedOut();
      const reads = {
        'events': 'id, title',
        'rsvps': 'event_id, response',
        'secret_santa': 'event_id',
      };
      for (final MapEntry(key: table, value: columns) in reads.entries) {
        await expectLater(
          db.from(table).select(columns),
          refusedWith(permissionDenied),
          reason: table,
        );
      }
    });

    test('the repository reads nothing and can\'t answer, and both server '
        'functions are refused', () async {
      final groupId = await samSendsTheSwap();
      final db = stack.signedOut();
      final events = SupabaseEventsRepository(db);
      // The grants refuse every call with 42501, read from the error's own
      // code in every method, so each is notFound (`EventsProblem`). The
      // app never asks signed out: sign-in comes first.
      await expectLater(
        events.upcoming(groupId, todayIn(FakeTimeZone.central)),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        events.hasAnyEvent(groupId),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        events.event(swapId),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        events.answer(
          swapId,
          personId: jordan.id,
          response: RsvpResponse.going,
        ),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        events.update(swapId, swap, zone: FakeTimeZone.central),
        failsWith(EventsProblem.notFound),
      );
      await expectLater(
        events.create(
          groupId,
          swap,
          zone: FakeTimeZone.central,
          eventId: randomUuid(Random(3)),
        ),
        failsWith(EventsProblem.notFound),
      );
      expect(
        (await asSam.events.event(swapId)).answers[jordan.id],
        isNot(RsvpResponse.going),
        reason: 'Jordan\'s own answer stands; nobody signed out changed it',
      );
      await expectLater(
        db.rpc<Object?>(
          'update_event',
          params: {
            'target_event_id': swapId,
            'event_title': 'Signed out',
            'event_starts_at': null,
            'event_starts_on': '2026-12-24',
            'event_place_name': null,
            'event_address': null,
            'event_note': null,
            'secret_santa_on': false,
          },
        ),
        refusedWith(permissionDenied),
      );
      await expectLater(
        db.rpc<Object?>(
          'create_event',
          params: {
            'event_group_id': groupId,
            'event_title': 'Signed out',
            'event_starts_at': null,
            'event_starts_on': '2026-12-24',
            'event_place_name': null,
            'event_address': null,
            'event_note': null,
            'secret_santa_on': false,
            'new_event_id': randomUuid(Random(2)),
          },
        ),
        refusedWith(permissionDenied),
      );
      expectTheSwap((await asSam.events.event(swapId)).event, groupId: groupId);
    });
  });
}
