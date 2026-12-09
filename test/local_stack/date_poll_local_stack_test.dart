// Sprint 7's date poll through the app's real repositories, on the real
// SupabaseClient, against the LOCAL Supabase stack, as each test person.
// The fakes' tests prove the screens; this proves the server's side of the
// "Done when" lines the database tests also cover, but through the code the
// app runs:
//
//   1. "A poll can't be sent with 1 day, and the server refuses a sixth":
//      Sam's poll of 1 day and of 6 days are refused; 5 days go.
//   2. "A vote can be changed until the pick, and not after": Jordan votes
//      and changes his vote; an outsider can't vote; after the pick a vote
//      is refused (pollClosed).
//   3. "Only the host sees Pick and Nudge": Jordan can't pick or nudge;
//      Sam nudges Casey, who hasn't voted, and can't nudge Jordan, who has.
//   4. "After Pick, friends who said they can are Going, the rest are
//      asked, and everyone gets the push": the pick marks Sam, Jordan and
//      Riley Going and leaves the rest with no answer; every member but
//      Sam has a poll_new row before it and a poll_picked row after it
//      (what a push is sent from), Casey's reading the day on the
//      bell, and an outsider has none. Casey's vote is no longer waited on.
//      A real push to a phone is a step on a real phone.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/date_poll_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It needs what santa_flow_local_stack_test.dart needs: Sam in no group or
// in The Usuals, the other five in no group or in his, and Alex in no
// group; `supabase db reset` puts that back. Each run makes a poll of its
// own, with a fresh id, and leaves it behind: a pick can't be undone. It
// uses days in 2030, so none is over whenever it runs.
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/supabase_inbox_repository.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/nudge/supabase_nudge_repository.dart';
import 'package:rounds/features/poll/poll_draft.dart';
import 'package:rounds/features/poll/supabase_polls_repository.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

final othersInTheGroup = [jordan, riley, casey, morgan, taylor];

/// This run's poll.
final pollId = randomUuid();

/// Five days at 8 PM Central, none ever over.
final days = [for (var d = 15; d <= 19; d++) CalendarDay(2030, 1, d)];

PollDraft draftOf(List<CalendarDay> offered) =>
    PollDraft(title: 'Game night', days: offered, time: const ClockTime(20, 0));

Matcher failsWith(EventsProblem problem) =>
    throwsA(isA<EventsFailure>().having((f) => f.problem, 'problem', problem));

Matcher nudgeRefused() => throwsA(isA<NudgeFailure>());

void main() {
  late LocalStack stack;
  late Map<TestPerson, LocalPerson> as;
  late Map<TestPerson, SupabasePollsRepository> polls;
  late Map<TestPerson, SupabaseInboxRepository> bells;

  setUpAll(() async {
    stack = await LocalStack.find();
    as = {
      for (final person in testPeople) person: await stack.signInAs(person),
    };
    polls = {
      for (final e in as.entries)
        e.key: SupabasePollsRepository(e.value.client),
    };
    bells = {
      for (final e in as.entries)
        e.key: SupabaseInboxRepository(e.value.client),
    };
  });
  tearDownAll(() => stack.close());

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

  Future<String>? groupOnce;

  /// The Usuals as the other local tests make them; Alex in no group.
  Future<String> theUsuals() => groupOnce ??= () async {
    final asSam = as[sam]!;
    await withProfile(asSam, 3, 14);
    String groupId;
    try {
      groupId = await asSam.crew.startGroup('The Usuals');
    } on CrewFailure catch (failure) {
      expect(failure.problem, CrewProblem.alreadyInGroup);
      groupId = (await asSam.crew.myGroupId(sam.id))!;
    }
    final invite = await asSam.crew.invite(groupId);
    for (final (n, person) in othersInTheGroup.indexed) {
      await withProfile(as[person]!, 6 + n, 1 + n);
      expect(await as[person]!.crew.joinGroup(invite.code), groupId);
    }
    await withProfile(as[alex]!, 11, 30);
    expect(
      await as[alex]!.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    return groupId;
  }();

  Future<void>? sentOnce;

  /// Step 1: one day and six days refused, then five days sent.
  Future<void> sent() => sentOnce ??= () async {
    final groupId = await theUsuals();
    await expectLater(
      polls[sam]!.createPoll(
        draftOf(days.take(1).toList()),
        groupId: groupId,
        zoneName: 'America/Chicago',
        eventId: randomUuid(),
      ),
      failsWith(EventsProblem.refused),
    );
    await expectLater(
      polls[sam]!.createPoll(
        draftOf([...days, const CalendarDay(2030, 1, 20)]),
        groupId: groupId,
        zoneName: 'America/Chicago',
        eventId: randomUuid(),
      ),
      failsWith(EventsProblem.refused),
    );
    expect(
      await polls[sam]!.createPoll(
        draftOf(days),
        groupId: groupId,
        zoneName: 'America/Chicago',
        eventId: pollId,
      ),
      pollId,
    );
  }();

  Future<List<String>> optionIds() async {
    final detail = await as[jordan]!.events.event(pollId);
    return [for (final o in detail.poll!.options) o.id];
  }

  test('a poll of 1 day and of 6 are refused, 5 are sent', () async {
    await sent();
    final detail = await as[sam]!.events.event(pollId);
    expect(detail.poll!.options, hasLength(5));
    expect(detail.event.isPolling, isTrue);
    // The host starts as Can on every day.
    for (final option in detail.poll!.options) {
      expect(detail.poll!.voteOf(option.id, sam.id), isTrue);
    }
  });

  test('every member but the host is told of the new poll, an outsider '
      'is not', () async {
    await sent();
    for (final person in othersInTheGroup) {
      final rows = await bells[person]!.recent();
      expect(rows.where((r) => r.eventId == pollId).map((r) => r.kind), [
        PushKind.pollNew,
      ], reason: '${person.firstName} is told once');
    }
    expect(
      (await bells[sam]!.recent()).where((r) => r.eventId == pollId),
      isEmpty,
    );
    expect(
      (await bells[alex]!.recent()).where((r) => r.eventId == pollId),
      isEmpty,
    );
  });

  Future<void>? votedOnce;

  /// Step 2: the votes, one changed, an outsider refused.
  Future<void> voted() => votedOnce ??= () async {
    await sent();
    final ids = await optionIds();
    final asJordan = polls[jordan]!;
    await asJordan.vote(ids[0], available: true);
    await asJordan.vote(ids[0], available: false);
    await asJordan.vote(ids[0], available: true); // changed twice
    await asJordan.vote(ids[1], available: true);
    await polls[riley]!.vote(ids[1], available: true);
    await polls[morgan]!.vote(ids[1], available: false);
    await expectLater(
      polls[alex]!.vote(ids[1], available: true),
      failsWith(EventsProblem.notFound),
    );
  }();

  test(
    'a vote can be changed before the pick; an outsider can\'t vote',
    () async {
      await voted();
      final ids = await optionIds();
      final poll = (await as[sam]!.events.event(pollId)).poll!;
      expect(poll.voteOf(ids[0], jordan.id), isTrue);
      expect(poll.voteOf(ids[1], riley.id), isTrue);
      expect(poll.voteOf(ids[1], morgan.id), isFalse);
      expect(poll.voteOf(ids[1], alex.id), isNull);
      expect(poll.hasAnswered(casey.id), isFalse);
      // A change back to Can't is kept too.
      await polls[jordan]!.vote(ids[0], available: false);
      expect(
        (await as[sam]!.events.event(pollId)).poll!.voteOf(ids[0], jordan.id),
        isFalse,
      );
      await polls[jordan]!.vote(ids[0], available: true);
    },
  );

  test('only the host can pick or nudge', () async {
    await voted();
    final ids = await optionIds();
    await expectLater(
      polls[jordan]!.pick(pollId, ids[1]),
      failsWith(EventsProblem.notFound),
    );
    await expectLater(
      polls[alex]!.pick(pollId, ids[1]),
      failsWith(EventsProblem.notFound),
    );
    expect(
      (await as[sam]!.events.event(pollId)).event.isPolling,
      isTrue,
      reason: 'a refused pick changes nothing',
    );
    final nudges = {
      for (final e in as.entries)
        e.key: SupabaseNudgeRepository(e.value.client, const SystemClock()),
    };
    await expectLater(
      nudges[jordan]!.send(pollId, casey.id, NudgeKind.poll),
      nudgeRefused(),
    );
    // Sam may nudge Casey, who hasn't voted, and not Jordan, who has.
    await nudges[sam]!.send(pollId, casey.id, NudgeKind.poll);
    await expectLater(
      nudges[sam]!.send(pollId, jordan.id, NudgeKind.poll),
      nudgeRefused(),
    );
    expect(
      (await bells[casey]!.recent())
          .where((r) => r.eventId == pollId)
          .map((r) => r.kind),
      containsAll([PushKind.pollNew, PushKind.pollNudge]),
    );
    expect(
      (await bells[casey]!.unanswered(
        personId: casey.id,
        rsvpEvents: {},
        santaEvents: {},
        pollEvents: {pollId},
        now: DateTime.now().toUtc(),
      )).poll,
      {pollId},
      reason: 'Casey still owes a vote',
    );
  });

  Future<void>? pickedOnce;

  Future<void> picked() => pickedOnce ??= () async {
    await voted();
    final ids = await optionIds();
    await polls[sam]!.pick(pollId, ids[1]);
  }();

  test('after Pick, who said Can is Going, the rest are asked, everyone '
      'but the host is told the day', () async {
    await picked();
    final detail = await as[casey]!.events.event(pollId);
    expect(detail.event.isPolling, isFalse);
    expect(detail.answers, {
      sam.id: RsvpResponse.going,
      jordan.id: RsvpResponse.going,
      riley.id: RsvpResponse.going,
    });
    for (final person in [casey, morgan, taylor]) {
      expect(detail.answerOf(person.id), isNull);
    }
    final day = detail.event.start;
    expect(day!.timeIn(FakeTimeZone.central), const ClockTime(20, 0));

    for (final person in othersInTheGroup) {
      final rows = (await bells[person]!.recent()).where(
        (r) => r.eventId == pollId && r.kind == PushKind.pollPicked,
      );
      expect(rows, hasLength(1), reason: '${person.firstName} is told');
      final InboxItem row = rows.single;
      expect(row.start, day, reason: 'the row carries the day picked');
      expect(row.title, 'Game night');
    }
    for (final person in [sam, alex]) {
      expect(
        (await bells[person]!.recent()).where(
          (r) => r.eventId == pollId && r.kind == PushKind.pollPicked,
        ),
        isEmpty,
        reason: '${person.firstName} is told nothing',
      );
    }
    expect(
      (await bells[casey]!.unanswered(
        personId: casey.id,
        rsvpEvents: {},
        santaEvents: {},
        pollEvents: {pollId},
        now: DateTime.now().toUtc(),
      )).poll,
      isEmpty,
      reason: 'a picked poll waits on no vote',
    );
  });

  test('after the pick a vote is refused, the same pick is a no-op, '
      'another day is refused', () async {
    await picked();
    final ids = await optionIds();
    await expectLater(
      polls[jordan]!.vote(ids[0], available: false),
      failsWith(EventsProblem.pollClosed),
    );
    await expectLater(
      polls[casey]!.vote(ids[1], available: true),
      failsWith(EventsProblem.pollClosed),
    );
    await polls[sam]!.pick(pollId, ids[1]);
    await expectLater(
      polls[sam]!.pick(pollId, ids[2]),
      failsWith(EventsProblem.pollClosed),
    );
    final poll = (await as[sam]!.events.event(pollId)).poll!;
    expect(poll.voteOf(ids[0], jordan.id), isTrue, reason: 'votes are kept');
    expect(
      (await bells[riley]!.recent()).where(
        (r) => r.eventId == pollId && r.kind == PushKind.pollPicked,
      ),
      hasLength(1),
      reason: 'picking the same day again tells no one twice',
    );
  });
}
