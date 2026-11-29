// Sprint 3's Secret Santa through the app's real repository,
// SupabaseSantaRepository, on the real SupabaseClient, against the LOCAL
// Supabase stack. The repository's own tests talk to a stand-in for
// PostgREST; this proves its requests against the real one, with its real
// access rules, as each test person.
//
// The story, each step once, from whichever test needs it first, so any
// one test can also run alone (--plain-name):
//   1. Sam makes a swap with Secret Santa on in The Usuals (Sam, Jordan,
//      Riley, Casey, Morgan and Taylor). Alex stays in no group.
//   2. Everyone reads it with nobody answered. Alex, outside the group,
//      and the signed-out caller read nothing.
//   3. Sam and Jordan say "I'm in": too few to draw. Riley joins, and Sam
//      pairs himself with Jordan: both must then give to Riley, so the
//      draw is impossible, and writes nothing.
//   4. Sam takes the pair away, Casey and Morgan join, Taylor says "Not
//      this year", and Sam sets a $25 gift limit and two pairs. Jordan
//      writes a wish list. Only Sam reads the pairs.
//   5. Jordan can't draw; Sam does. Each of the five gets one match, never
//      themselves or a pair, each received once; Taylor gets none. Jordan's
//      Santa reads his list. A second draw, a late "I'm in" and a new gift
//      limit are refused; a wish list still saves.
//
// Run it with the local stack up (supabase start):
//   flutter test --tags local_stack --run-skipped test/local_stack/santa_flow_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// A draw can't be undone, so each run makes a swap of its own, with a
// fresh id, and leaves it behind. The people and The Usuals are made as
// the events flow makes them, and kept if they are there: hand testing
// can break that (see events_flow_local_stack_test.dart), and
// `supabase db reset` puts it back.
@Tags(['local_stack'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/data/supabase_santa_repository.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// Everyone in The Usuals but Sam.
final othersInTheGroup = [jordan, riley, casey, morgan, taylor];

/// This run's swap. A fresh id each run: a drawn swap can't be drawn again.
final swapId = randomUuid();

const jordansWish = WishList(
  note: 'Cozy things. No candles.',
  links: [
    WishLink(url: 'https://www.example.com/socks', name: 'Wool socks'),
    WishLink(url: 'https://example.org/tea'),
  ],
);

Matcher failsWith(SantaProblem problem) =>
    throwsA(isA<SantaFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late Map<TestPerson, LocalPerson> as;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    as = {
      sam: asSam,
      for (final person in [...othersInTheGroup, alex])
        person: await stack.signInAs(person),
    };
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

  Future<String>? swapOnce;

  /// Step 1: The Usuals, as the events flow makes them, and this run's
  /// swap, Secret Santa on. Returns the group's id.
  Future<String> theSwap() => swapOnce ??= () async {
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
      final who = as[person]!;
      await withProfile(who, 6 + n, 1 + n);
      expect(await who.crew.joinGroup(invite.code), groupId);
    }
    await withProfile(as[alex]!, 11, 30);
    expect(
      await as[alex]!.crew.myGroupId(alex.id),
      isNull,
      reason: 'Alex must be in no group. Run supabase db reset.',
    );
    await asSam.events.create(
      groupId,
      EventDraft(
        title: 'Secret Santa swap',
        day: const CalendarDay(2026, 12, 19),
        secretSanta: true,
      ),
      zone: FakeTimeZone.central,
      eventId: swapId,
    );
    return groupId;
  }();

  Future<void>? impossibleOnce;

  /// Step 3: too few, then an impossible pair, then the pair taken away.
  Future<void> triedTooSoon() => impossibleOnce ??= () async {
    await theSwap();
    for (final person in [sam, jordan]) {
      await as[person]!.santa.answer(
        swapId,
        personId: person.id,
        answer: SantaAnswer.joined,
      );
    }
    await expectLater(asSam.santa.draw(swapId), failsWith(SantaProblem.tooFew));
    await as[riley]!.santa.answer(
      swapId,
      personId: riley.id,
      answer: SantaAnswer.joined,
    );
    await asSam.santa.addPair(swapId, SantaPair(sam.id, jordan.id));
    await expectLater(
      asSam.santa.draw(swapId),
      failsWith(SantaProblem.impossible),
    );
  }();

  Future<void>? setUpOnce;

  /// Step 4: everyone answers, Sam sets the swap up, and Jordan writes his
  /// list.
  Future<void> setUpForTheDraw() => setUpOnce ??= () async {
    await triedTooSoon();
    await asSam.santa.removePair(swapId, SantaPair(jordan.id, sam.id));
    for (final person in [casey, morgan]) {
      await as[person]!.santa.answer(
        swapId,
        personId: person.id,
        answer: SantaAnswer.joined,
      );
    }
    await as[taylor]!.santa.answer(
      swapId,
      personId: taylor.id,
      answer: SantaAnswer.notThisYear,
    );
    await asSam.santa.setGiftLimit(swapId, dollars: 25);
    await asSam.santa.addPair(swapId, SantaPair(sam.id, jordan.id));
    await asSam.santa.addPair(swapId, SantaPair(casey.id, riley.id));
    await as[jordan]!.santa.saveWish(
      swapId,
      personId: jordan.id,
      wish: jordansWish,
    );
  }();

  Future<void>? drawOnce;

  /// Step 5: Sam draws.
  Future<void> drawn() => drawOnce ??= () async {
    await setUpForTheDraw();
    await asSam.santa.draw(swapId);
  }();

  group('before anyone answers', () {
    test('everyone in the group reads it: Sam hosts, no gift limit, not '
        'drawn, and all six have yet to answer', () async {
      final groupId = await theSwap();
      for (final person in [sam, ...othersInTheGroup]) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        final name = person.firstName;
        expect(detail.groupId, groupId, reason: name);
        expect(detail.hostId, sam.id, reason: name);
        expect(detail.isHost, person == sam, reason: name);
        expect(detail.budgetCents, isNull, reason: name);
        expect(detail.isDrawn, isFalse, reason: name);
        expect(detail.myAnswer, isNull, reason: name);
        expect(detail.answers, isEmpty, reason: name);
        expect(detail.unansweredIds.toSet(), {
          for (final p in [sam, ...othersInTheGroup]) p.id,
        }, reason: name);
        expect(detail.myWish, WishList.empty, reason: name);
        expect(detail.match, isNull, reason: name);
      }
    });

    test('Alex, outside the group, can\'t see it, answer it or write a '
        'list for it', () async {
      await theSwap();
      final asAlex = as[alex]!;
      await expectLater(
        asAlex.santa.load(swapId, personId: alex.id),
        failsWith(SantaProblem.notFound),
      );
      await expectLater(
        asAlex.santa.answer(
          swapId,
          personId: alex.id,
          answer: SantaAnswer.joined,
        ),
        failsWith(SantaProblem.refused),
      );
      await expectLater(
        asAlex.santa.saveWish(swapId, personId: alex.id, wish: jordansWish),
        failsWith(SantaProblem.refused),
      );
    });

    test('signed out, nothing is read or written', () async {
      await theSwap();
      final signedOut = SupabaseSantaRepository(stack.signedOut());
      await expectLater(
        signedOut.load(swapId, personId: jordan.id),
        failsWith(SantaProblem.refused),
      );
      await expectLater(
        signedOut.answer(
          swapId,
          personId: jordan.id,
          answer: SantaAnswer.joined,
        ),
        failsWith(SantaProblem.refused),
      );
      await expectLater(
        signedOut.draw(swapId),
        failsWith(SantaProblem.refused),
      );
    });
  });

  group('a draw that can\'t happen yet', () {
    test('two in is too few; three with a pair that leaves no way is '
        'impossible, and nothing is written', () async {
      await triedTooSoon();
      final detail = await asSam.santa.load(swapId, personId: sam.id);
      expect(detail.isDrawn, isFalse);
      expect(detail.joinedIds.toSet(), {sam.id, jordan.id, riley.id});
      expect(detail.match, isNull);
    });
  });

  group('setting up', () {
    test('an answer is the person\'s own, changeable, and everyone reads '
        'who\'s in', () async {
      await setUpForTheDraw();
      await expectLater(
        as[jordan]!.santa.answer(
          swapId,
          personId: riley.id,
          answer: SantaAnswer.notThisYear,
        ),
        failsWith(SantaProblem.refused),
      );
      for (final person in [sam, ...othersInTheGroup]) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        expect(detail.joinedIds.toSet(), {
          sam.id,
          jordan.id,
          riley.id,
          casey.id,
          morgan.id,
        }, reason: person.firstName);
        expect(detail.notThisYearIds, [taylor.id], reason: person.firstName);
        expect(detail.unansweredIds, isEmpty, reason: person.firstName);
        expect(detail.budgetDollars, 25, reason: person.firstName);
      }
    });

    test('only Sam reads the pairs', () async {
      await setUpForTheDraw();
      final host = await asSam.santa.load(swapId, personId: sam.id);
      expect(host.pairs.toSet(), {
        SantaPair(sam.id, jordan.id),
        SantaPair(riley.id, casey.id),
      });
      for (final person in othersInTheGroup) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        expect(detail.pairs, isEmpty, reason: person.firstName);
      }
    });

    test('only Sam sets it up, and the server checks what he sends', () async {
      await setUpForTheDraw();
      final asJordan = as[jordan]!;
      await expectLater(
        asJordan.santa.setGiftLimit(swapId, dollars: 10),
        failsWith(SantaProblem.notFound),
      );
      await expectLater(
        asJordan.santa.addPair(swapId, SantaPair(riley.id, morgan.id)),
        failsWith(SantaProblem.notFound),
      );
      await expectLater(
        asSam.santa.setGiftLimit(swapId, dollars: 1001),
        failsWith(SantaProblem.badField),
      );
      await expectLater(
        asSam.santa.addPair(swapId, SantaPair(sam.id, alex.id)),
        failsWith(SantaProblem.notInGroup),
      );
      await expectLater(
        asSam.santa.addPair(swapId, SantaPair(sam.id, sam.id)),
        failsWith(SantaProblem.badField),
      );
    });

    test('Jordan reads his own wish list; nobody else does before the '
        'draw', () async {
      await setUpForTheDraw();
      final own = await as[jordan]!.santa.load(swapId, personId: jordan.id);
      expect(own.myWish, jordansWish);
      expect(own.myWish.links.first.site, 'example.com');
      for (final person in [sam, riley, casey, morgan, taylor]) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        expect(detail.myWish, WishList.empty, reason: person.firstName);
        expect(detail.match, isNull, reason: person.firstName);
      }
    });

    test('a link that isn\'t http or https is refused', () async {
      await setUpForTheDraw();
      await expectLater(
        as[morgan]!.santa.saveWish(
          swapId,
          personId: morgan.id,
          wish: const WishList(links: [WishLink(url: 'ftp://example.com')]),
        ),
        failsWith(SantaProblem.badField),
      );
    });
  });

  group('the draw', () {
    test('only Sam draws', () async {
      await setUpForTheDraw();
      await expectLater(
        as[jordan]!.santa.draw(swapId),
        failsWith(SantaProblem.notFound),
      );
      await drawn();
    });

    test('each of the five reads one match, never themselves or their '
        'pair, with the match\'s first name; each is received once; Taylor '
        'has none', () async {
      await drawn();
      final blocked = {
        SantaPair(sam.id, jordan.id),
        SantaPair(riley.id, casey.id),
      };
      final names = {for (final person in testPeople) person.id: person};
      final received = <String>[];
      for (final person in [sam, jordan, riley, casey, morgan]) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        final name = person.firstName;
        expect(detail.isDrawn, isTrue, reason: name);
        final match = detail.match!;
        expect(match.receiverId, isNot(person.id), reason: name);
        expect(
          blocked,
          isNot(contains(SantaPair(person.id, match.receiverId))),
          reason: name,
        );
        expect(match.name, names[match.receiverId]!.firstName, reason: name);
        received.add(match.receiverId);
      }
      expect(received.toSet(), hasLength(5));
      final asTaylor = await as[taylor]!.santa.load(
        swapId,
        personId: taylor.id,
      );
      expect(asTaylor.isDrawn, isTrue);
      expect(asTaylor.match, isNull);
    });

    test('Jordan\'s Santa reads his wish list; everyone else reads only '
        'their own', () async {
      await drawn();
      for (final person in [sam, riley, casey, morgan, taylor]) {
        final detail = await as[person]!.santa.load(
          swapId,
          personId: person.id,
        );
        final mine = detail.match?.receiverId == jordan.id;
        expect(
          detail.match?.wish,
          mine ? jordansWish : anyOf(isNull, WishList.empty),
          reason: person.firstName,
        );
      }
    });

    test('a second draw, a late "I\'m in" and a new gift limit are '
        'refused; a wish list still saves', () async {
      await drawn();
      await expectLater(
        asSam.santa.draw(swapId),
        failsWith(SantaProblem.alreadyDrawn),
      );
      await expectLater(
        as[taylor]!.santa.answer(
          swapId,
          personId: taylor.id,
          answer: SantaAnswer.joined,
        ),
        failsWith(SantaProblem.alreadyDrawn),
      );
      await expectLater(
        asSam.santa.setGiftLimit(swapId, dollars: 30),
        failsWith(SantaProblem.alreadyDrawn),
      );
      await expectLater(
        asSam.santa.removePair(swapId, SantaPair(sam.id, jordan.id)),
        failsWith(SantaProblem.alreadyDrawn),
      );
      const later = WishList(note: 'Anything warm');
      await as[morgan]!.santa.saveWish(
        swapId,
        personId: morgan.id,
        wish: later,
      );
      final detail = await as[morgan]!.santa.load(swapId, personId: morgan.id);
      expect(detail.myWish, later);
    });
  });
}
