// The rest of what the Secret Santa screen changes: the wish list, the
// host's gift limit and pairs, and the draw. Each says what is saving while
// it saves, returns null or the problem to word, and reads the Secret
// Santa again once it saves or the server says it has moved on. Also the
// pull down.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_detail.dart';
import 'package:rounds/features/santa/models/santa_match.dart';
import 'package:rounds/features/santa/models/santa_pair.dart';
import 'package:rounds/features/santa/models/wish_list.dart';
import 'package:rounds/features/santa/state/santa_controller.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';

import '../../support/fake_santa_repository.dart';
import 'santa_state_kit.dart';

void main() {
  late FakeSantaRepository santa;
  late ProviderContainer container;

  SantaController controller() =>
      container.read(santaControllerProvider(swapId).notifier);
  SantaWork? working() => container.read(santaControllerProvider(swapId));
  Future<SantaDetail> detail() =>
      container.read(santaDetailProvider(swapId).future);

  Future<void> signInAs(TestPerson person) async {
    santa = theSwap(person);
    container = santaContainer(person, santa);
    await detail();
  }

  group('the wish list', () {
    setUp(() => signInAs(jordan));

    test('saves whole, says so while it saves, and is read again', () async {
      santa.hold = Completer();
      const wish = WishList(
        note: 'Cozy things',
        links: [WishLink(url: 'https://example.com/socks')],
      );
      final saving = controller().saveWish(wish);
      expect(working(), SantaWork.savingWish);
      santa.hold!.complete();

      expect(await saving, isNull);
      expect(working(), isNull);
      expect(santa.wishesSaved, [wish]);
      expect((await detail()).myWish, wish);
      expect(santa.loads, hasLength(2));
    });

    test('still saves after the draw', () async {
      santa.drawnAt = DateTime.utc(2026, 12, 10, 20);
      expect(await controller().saveWish(const WishList(note: 'Tea')), isNull);
    });

    test('a refused list is the problem, and nothing is read again', () async {
      santa.wishFailure = const SantaFailure(SantaProblem.badField);
      expect(
        await controller().saveWish(const WishList(note: 'x')),
        SantaProblem.badField,
      );
      expect(working(), isNull);
      await pumpEventQueue();
      expect(santa.loads, hasLength(1));
    });

    testWidgets('one that runs past the give-up time is unreachable', (
      tester,
    ) async {
      santa.hold = Completer();
      SantaProblem? outcome;
      var done = false;
      unawaited(
        controller().saveWish(WishList.empty).then((problem) {
          outcome = problem;
          done = true;
        }),
      );
      await tester.pump(LoadingTiming.giveUpAfter - const Duration(seconds: 1));
      expect(done, isFalse);
      expect(working(), SantaWork.savingWish);
      await tester.pump(const Duration(seconds: 1));
      expect(done, isTrue);
      expect(outcome, SantaProblem.unreachable);
      expect(working(), isNull);
      santa.hold!.complete();
    });
  });

  group('the host\'s setup', () {
    setUp(() => signInAs(sam));

    test('the gift limit, set and cleared, is read again', () async {
      expect(await controller().setGiftLimit(25), isNull);
      expect((await detail()).budgetDollars, 25);
      expect(await controller().setGiftLimit(null), isNull);
      expect((await detail()).budgetDollars, isNull);
      expect(santa.limitsSet, [25, null]);
    });

    test('a pair added and removed, and the screen reads them', () async {
      final pair = SantaPair(jordan.id, alex.id);
      final adding = controller().addPair(pair);
      expect(working(), SantaWork.changingPairs);
      expect(await adding, isNull);
      expect((await detail()).pairs, [pair]);

      expect(
        await controller().removePair(SantaPair(alex.id, jordan.id)),
        isNull,
      );
      expect((await detail()).pairs, isEmpty);
    });

    test('a pair with someone outside the group is notInGroup, and the '
        'Secret Santa is read again', () async {
      expect(
        await controller().addPair(SantaPair(jordan.id, 'someone-else')),
        SantaProblem.notInGroup,
      );
      await detail();
      expect(santa.loads, hasLength(2));
    });

    test('a bad gift limit is badField, and nothing is read again', () async {
      santa.setupFailure = const SantaFailure(SantaProblem.badField);
      expect(await controller().setGiftLimit(5000), SantaProblem.badField);
      await pumpEventQueue();
      expect(santa.loads, hasLength(1));
    });
  });

  group('the draw', () {
    setUp(() => signInAs(sam));

    void everyoneIn() {
      for (final person in [sam, jordan, alex]) {
        santa.answers[person.id] = SantaAnswer.joined;
      }
    }

    test('draws, says so while it draws, and reads the Secret Santa again '
        'with the host\'s own match', () async {
      everyoneIn();
      santa.hold = Completer();
      final drawing = controller().draw();
      expect(working(), SantaWork.drawing);
      santa.hold!.complete();

      expect(await drawing, isNull);
      expect(working(), isNull);
      final drawn = await detail();
      expect(drawn.isDrawn, isTrue);
      expect(
        drawn.match,
        SantaMatch(receiverId: jordan.id, name: 'Jordan', wish: WishList.empty),
      );
    });

    test('too few in is tooFew, and nothing is drawn', () async {
      santa.answers[sam.id] = SantaAnswer.joined;
      expect(await controller().draw(), SantaProblem.tooFew);
      expect((await detail()).isDrawn, isFalse);
    });

    test('impossible pairs say so, so the host removes one', () async {
      everyoneIn();
      santa.drawFailure = const SantaFailure(SantaProblem.impossible);
      expect(await controller().draw(), SantaProblem.impossible);
      expect(santa.drawnAt, isNull);
    });

    test('a second draw is alreadyDrawn, and the screen reads it '
        'drawn', () async {
      everyoneIn();
      expect(await controller().draw(), isNull);
      final loads = santa.loads.length;
      expect(await controller().draw(), SantaProblem.alreadyDrawn);
      await detail();
      expect(santa.loads, hasLength(loads + 1));
    });

    test('someone who isn\'t the host is told it isn\'t there', () async {
      await signInAs(jordan);
      everyoneIn();
      expect(await controller().draw(), SantaProblem.notFound);
      expect(santa.drawnAt, isNull);
    });
  });

  group('the pull down', () {
    setUp(() => signInAs(jordan));

    test('reads again, and shows what a friend changed', () async {
      santa.answers[riley.id] = SantaAnswer.joined;
      final read = await controller().refresh();
      expect(read.joinedIds, [riley.id]);
      expect(santa.loads, hasLength(2));
    });

    test('a failed one throws, and what was on screen stays', () async {
      santa.loadFailure = const SantaFailure(SantaProblem.unreachable);
      await expectLater(controller().refresh(), throwsA(isA<SantaFailure>()));
      final after = container.read(santaDetailProvider(swapId));
      expect(after.hasError, isTrue);
      expect(after.value?.personId, jordan.id);
    });
  });
}
