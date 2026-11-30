// Live answers through the app's real repository, SupabaseEventsRepository,
// on the real SupabaseClient and Supabase Realtime, against the LOCAL
// stack (Sprint 5's "Done when": "Going with 2 guests counts as 3, and
// shows on a second phone without a pull down").
//
//   1. A member's subscription hears another member's answer: Jordan
//      listens to the event (answerChanges) and to the group
//      (groupAnswerChanges); Riley answers Going with 2 guests; both of
//      Jordan's streams fire, and reading the event again shows Riley
//      going with 2 guests, 3 people.
//   2. An outsider's subscription hears nothing: Alex, in no group,
//      listens to the same event and to the group, and hears no change
//      when Riley answers, because Realtime checks rsvps' select policy for
//      each change.
//
// Each stream fires once as it joins (SupabaseAnswerChanges), so a test
// waits for that first, then counts what comes after the answer.
//
// Run it with the local stack up (supabase start; Realtime is on in
// supabase/config.toml):
//   flutter test --tags local_stack --run-skipped test/local_stack/live_answers_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It signs in as the seed's test people with the local-only password, and
// reads the address and publishable key from `supabase status`
// (test/local_stack/local_stack.dart). No key that bypasses row-level
// security. It needs what events_flow_local_stack_test.dart needs: Sam in
// no group or in the one he started, the other five in no group or in his,
// and Alex in no group; `supabase db reset` puts that back. Its event's id
// comes from a seeded random source, so a second run finds it made and
// answers it again.
@Tags(['local_stack'])
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];

/// The rest of The Usuals: everyone but Sam and Alex.
final othersInTheGroup = [
  for (final person in testPeople)
    if (person != sam && person != alex) person,
];

/// The event's id, from a seeded source so every run picks the same one.
final dinnerId = randomUuid(Random(20261205));

/// Long enough for a change to reach a phone on this computer's stack.
const heardWithin = Duration(seconds: 10);

/// How long an outsider is given to hear something they mustn't.
const quietFor = Duration(seconds: 5);

/// A stream's signals as they come, so a test can wait for the next one
/// or see that none came.
class Heard {
  Heard(Stream<void> stream) {
    _listening = stream.listen((_) {
      count++;
      _next?.complete();
      _next = null;
    });
  }

  late final StreamSubscription<void> _listening;
  Completer<void>? _next;
  int count = 0;

  /// Waits for the signal after the [count] heard so far.
  Future<void> next() {
    final waiting = _next ??= Completer<void>();
    return waiting.future.timeout(heardWithin);
  }

  Future<void> close() => _listening.cancel();
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late List<LocalPerson> asOthers;
  late LocalPerson asJordan;
  late LocalPerson asRiley;
  late LocalPerson asAlex;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asOthers = [
      for (final person in othersInTheGroup) await stack.signInAs(person),
    ];
    asJordan = asOthers.firstWhere((each) => each.person == jordan);
    asRiley = asOthers.firstWhere((each) => each.person == riley);
    asAlex = await stack.signInAs(alex);
  });
  tearDownAll(() => stack.close());

  /// [who] has a profile: kept if they have one, saved if not.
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

  Future<String>? dinnerOnce;

  /// Sam starts The Usuals, or keeps the group he started, the other five
  /// join it, and Sam makes the dinner, or finds it made. Alex stays in no
  /// group. Returns the group's id.
  Future<String> theDinner() => dinnerOnce ??= () async {
    await withProfile(asSam, 3, 14);
    String groupId;
    try {
      groupId = await asSam.crew.startGroup('The Usuals');
    } on CrewFailure catch (failure) {
      expect(failure.problem, CrewProblem.alreadyInGroup);
      groupId = (await asSam.crew.myGroupId(sam.id))!;
    }
    final invite = await asSam.crew.invite(groupId);
    for (final (n, who) in asOthers.indexed) {
      await withProfile(who, 6 + n, 1 + n);
      if (await who.crew.myGroupId(who.id) != groupId) {
        expect(await who.crew.joinGroup(invite.code), groupId);
      }
    }
    await withProfile(asAlex, 11, 30);
    expect(
      await asAlex.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    await asSam.events.create(
      groupId,
      EventDraft(
        title: 'Dinner at Sam’s',
        day: const CalendarDay(2026, 12, 5),
        time: const ClockTime(19, 0),
      ),
      zone: FakeTimeZone.central,
      eventId: dinnerId,
    );
    // Riley starts at Maybe, so Going is a change on every run.
    await asRiley.events.answer(
      dinnerId,
      personId: riley.id,
      response: RsvpResponse.maybe,
    );
    return groupId;
  }();

  test('a member hears another member\'s answer, on the event and on the '
      'group, and reads it again: going with 2 guests is 3', () async {
    final groupId = await theDinner();
    final onEvent = Heard(asJordan.events.answerChanges(dinnerId));
    final onGroup = Heard(asJordan.events.groupAnswerChanges(groupId));
    addTearDown(onEvent.close);
    addTearDown(onGroup.close);
    // Each fires once as it joins.
    await Future.wait([onEvent.next(), onGroup.next()]);

    final eventHeard = onEvent.next();
    final groupHeard = onGroup.next();
    await asRiley.events.answer(
      dinnerId,
      personId: riley.id,
      response: RsvpResponse.going,
      guests: 2,
    );
    await Future.wait([eventHeard, groupHeard]);

    final read = await asJordan.events.event(dinnerId);
    expect(read.answerOf(riley.id), RsvpResponse.going);
    expect(read.guestsOf(riley.id), 2);
    expect(1 + read.guestsOf(riley.id), 3, reason: 'Riley and 2 guests');

    // Put Riley back, for the next run and the next test.
    final backHeard = onEvent.next();
    await asRiley.events.answer(
      dinnerId,
      personId: riley.id,
      response: RsvpResponse.maybe,
    );
    await backHeard;
    expect((await asJordan.events.event(dinnerId)).guestsOf(riley.id), 0);
  });

  test(
    'an outsider\'s subscription hears nothing when a member answers',
    () async {
      final groupId = await theDinner();
      final member = Heard(asJordan.events.answerChanges(dinnerId));
      final outsiderOnEvent = Heard(asAlex.events.answerChanges(dinnerId));
      final outsiderOnGroup = Heard(asAlex.events.groupAnswerChanges(groupId));
      addTearDown(member.close);
      addTearDown(outsiderOnEvent.close);
      addTearDown(outsiderOnGroup.close);
      // Everyone joins, and fires once for it, outsider or not.
      await Future.wait([
        member.next(),
        outsiderOnEvent.next(),
        outsiderOnGroup.next(),
      ]);
      final outsiderJoined = (outsiderOnEvent.count, outsiderOnGroup.count);

      final memberHeard = member.next();
      await asRiley.events.answer(
        dinnerId,
        personId: riley.id,
        response: RsvpResponse.going,
        guests: 1,
      );
      await memberHeard;
      // Give the outsider's phone as long again to hear anything.
      await Future<void>.delayed(quietFor);
      expect(
        (outsiderOnEvent.count, outsiderOnGroup.count),
        outsiderJoined,
        reason: 'Alex is in no group and hears no answer',
      );

      await asRiley.events.answer(
        dinnerId,
        personId: riley.id,
        response: RsvpResponse.maybe,
      );
    },
  );
}
