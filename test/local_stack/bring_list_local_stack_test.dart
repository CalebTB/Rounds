// Sprint 12's "Done when" lines that need the real server, through the
// app's real SupabaseBringRepository on real SupabaseClients, against the
// LOCAL stack, as the test people. The screen's tests are in
// test/features/bring; the database's own rules are supabase/tests/
// bring_list_flow_test.sql and bring_list_access_test.sql.
//
//   1. "Two phones claim the same thing at the same moment: one gets it,
//      and the other is told it's taken." Two people, Future.wait, over
//      several fresh things.
//   2. "A second claim by the same person on the same event is refused."
//   3. "The person who added an unclaimed thing can remove it. Only the
//      host can remove a claimed one, and that friend gets the push." The
//      push's bell row (slot_removed) is read as the friend; the push
//      itself is a phone step.
//   4. "A claim made on one phone shows on another after a pull down." The
//      pull down is load.
//   Plus: cancelling the event deletes its list.
//
// Run it with the local stack up and the database reset:
//   flutter test --tags local_stack --run-skipped test/local_stack/bring_list_local_stack_test.dart
@Tags(['local_stack'])
library;

import 'dart:math' show Random;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/id_maker.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/data/supabase_bring_repository.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final taylor = testPeople[6];

class _SeededIds implements IdMaker {
  _SeededIds(this._random);
  final Random _random;
  @override
  String newId() => randomUuid(_random);
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;
  late LocalPerson asTaylor;
  late SupabaseBringRepository samBring;
  late SupabaseBringRepository jordanBring;
  late SupabaseBringRepository taylorBring;
  late String groupId;
  // Fresh ids each run, so a rerun never meets last run's cancelled event.
  final ids = _SeededIds(Random(DateTime.now().microsecondsSinceEpoch));
  var day = 0;

  Future<void> saveProfile(
    LocalPerson person,
    int month,
    int dayOfMonth,
  ) async {
    if (await person.profiles.hasProfile(person.id)) return;
    await person.profiles.saveProfile(
      person.id,
      ProfileDraft(
        firstName: person.person.firstName,
        birthMonth: month,
        birthDay: dayOfMonth,
      ),
    );
  }

  Future<void> bringIn(LocalPerson person) async {
    if (await person.crew.myGroupId(person.id) != null) return;
    final invite = await asSam.crew.invite(groupId);
    expect(await person.crew.joinGroup(invite.code), groupId);
  }

  /// A new event Sam hosts, with the Bring list on.
  Future<String> newEvent({bool bringList = true}) => asSam.events.create(
    groupId,
    EventDraft(
      title: 'Cookout ${++day}',
      day: CalendarDay(2030, 6, 1 + day % 28),
      bringList: bringList,
    ),
    zone: FakeTimeZone.central,
    eventId: ids.newId(),
  );

  Future<Object?> outcome(Future<Object?> Function() call) async {
    try {
      return await call();
    } on BringFailure catch (failure) {
      return failure;
    }
  }

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
    asTaylor = await stack.signInAs(taylor);
    await saveProfile(asSam, 3, 14);
    await saveProfile(asJordan, 7, 2);
    await saveProfile(asTaylor, 5, 9);
    groupId =
        await asSam.crew.myGroupId(sam.id) ??
        await asSam.crew.startGroup('The Usuals');
    await bringIn(asJordan);
    await bringIn(asTaylor);
    samBring = SupabaseBringRepository(asSam.client);
    jordanBring = SupabaseBringRepository(asJordan.client);
    taylorBring = SupabaseBringRepository(asTaylor.client);
  });
  tearDownAll(() => stack.close());

  test(
    'line 1: two phones claim one thing at once, one is told taken',
    () async {
      final eventId = await newEvent();
      for (var round = 0; round < 6; round++) {
        final slot = await samBring.add(eventId, 'Chips $round');
        // Alternate who is listed first so neither person always leads.
        final jordanFirst = round.isEven;
        final calls = [
          () => outcome(() => jordanBring.claim(slot.id)),
          () => outcome(() => taylorBring.claim(slot.id)),
        ];
        final results = await Future.wait([
          for (final call in jordanFirst ? calls : calls.reversed) call(),
        ]);
        final ordered = jordanFirst ? results : results.reversed.toList();
        final jordanWon = ordered[0] is! BringFailure;
        expect(
          ordered.whereType<BringFailure>().length,
          1,
          reason: 'round $round: $ordered',
        );
        expect(
          ordered[jordanWon ? 1 : 0],
          const BringFailure(BringProblem.taken),
          reason: 'round $round',
        );
        final winner = jordanWon ? jordan : taylor;
        final read = await samBring.load(eventId, personId: sam.id);
        expect(
          read.slots.firstWhere((s) => s.id == slot.id).claimedBy,
          winner.id,
          reason: 'round $round',
        );
        // Free the winner for the next round.
        await (jordanWon ? jordanBring : taylorBring).undo(slot.id);
      }
    },
  );

  test('line 2: a second claim on the same event is refused', () async {
    final eventId = await newEvent();
    final first = await samBring.add(eventId, 'Ice');
    final second = await samBring.add(eventId, 'Cups');
    await jordanBring.claim(first.id);
    await expectLater(
      jordanBring.claim(second.id),
      throwsA(const BringFailure(BringProblem.alreadyClaimed)),
    );
    // Claiming the one already held changes nothing.
    expect((await jordanBring.claim(first.id)).claimedBy, jordan.id);
    await jordanBring.undo(first.id);
    expect((await jordanBring.claim(second.id)).claimedBy, jordan.id);
  });

  test('line 3: who can remove what, and the friend is told', () async {
    final eventId = await newEvent();
    final mine = await jordanBring.add(eventId, 'Napkins');
    await jordanBring.remove(mine.id);
    expect((await samBring.load(eventId, personId: sam.id)).slots, isEmpty);

    final slot = await jordanBring.add(eventId, 'Burgers');
    await taylorBring.claim(slot.id);
    // The adder can't remove it once a friend holds it; a friend who
    // didn't add it can't either.
    await expectLater(
      jordanBring.remove(slot.id),
      throwsA(const BringFailure(BringProblem.notYours)),
    );
    final other = await jordanBring.add(eventId, 'Salad');
    await expectLater(
      taylorBring.remove(other.id),
      throwsA(const BringFailure(BringProblem.notYours)),
    );
    // Nobody was told yet.
    Future<List<dynamic>> bell() => asTaylor.client
        .from('notifications')
        .select('kind, actor_id, data')
        .eq('user_id', taylor.id)
        .eq('event_id', eventId)
        .eq('kind', 'slot_removed');
    expect(await bell(), isEmpty);

    await samBring.remove(slot.id);
    final rows = await bell();
    expect(rows, hasLength(1));
    expect(rows.single['actor_id'], sam.id);
    expect((rows.single['data'] as Map)['label'], 'Burgers');
    final left = await samBring.load(eventId, personId: sam.id);
    expect(left.slots.map((s) => s.label), ['Salad']);
    // The host removing an unclaimed thing tells nobody.
    await samBring.remove(other.id);
    expect(await bell(), hasLength(1));
  });

  test(
    'line 4: a claim on one phone shows on another after a pull down',
    () async {
      final eventId = await newEvent();
      final slot = await samBring.add(eventId, 'Lemonade');
      final before = await taylorBring.load(eventId, personId: taylor.id);
      expect(before.slots.single.claimedBy, isNull);
      await jordanBring.claim(slot.id);
      final after = await taylorBring.load(eventId, personId: taylor.id);
      expect(after.slots.single.claimedBy, jordan.id);
      expect(after.canClaim, isTrue);
      expect(
        (await jordanBring.load(eventId, personId: jordan.id)).mine?.id,
        slot.id,
      );
    },
  );

  test('cancelling the event deletes its list', () async {
    final eventId = await newEvent();
    final slot = await samBring.add(eventId, 'Buns');
    await jordanBring.claim(slot.id);
    await asSam.events.cancel(eventId);
    final read = await taylorBring.load(eventId, personId: taylor.id);
    expect(read.slots, isEmpty);
    await expectLater(
      jordanBring.add(eventId, 'More'),
      throwsA(const BringFailure(BringProblem.cancelled)),
    );
  });

  test('a list that is switched off refuses things', () async {
    final eventId = await newEvent(bringList: false);
    await expectLater(
      jordanBring.add(eventId, 'Nothing'),
      throwsA(const BringFailure(BringProblem.off)),
    );
  });
}
