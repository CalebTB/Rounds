// The bring list's claims, Undos, adds and removes (Motion 20: it moves
// the moment you tap and saves behind it; tiles keep their places), what
// each does when the server says no or doesn't answer, and the pull down
// that puts the list back in order.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/bring/data/bring_failure.dart';
import 'package:rounds/features/bring/models/bring_list.dart';
import 'package:rounds/features/bring/state/bring_controller.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_bring_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// Sam hosts dinner. Alex claims the pie; Jordan added the rolls; the
/// salad and the cake are open. Jordan reads rolls, salad, cake, pie.
FakeBringRepository dinner(TestPerson signedIn) {
  final bring = FakeBringRepository(caller: () => signedIn.id, hostId: sam.id);
  return bring
    ..slots.addAll([
      bring.slot('pie', 'Pie', minute: 0, claimedBy: alex.id),
      bring.slot('rolls', 'Rolls', minute: 5, addedBy: jordan.id),
      bring.slot('salad', 'Salad', minute: 10),
      bring.slot('cake', 'Cake', minute: 15),
    ]);
}

/// A container signed in as [person], reading [bring], with the list read.
Future<ProviderContainer> bringContainer(
  TestPerson person,
  FakeBringRepository bring,
) async {
  final container = ProviderContainer(
    overrides: [
      authServiceProvider.overrideWithValue(FakeAuth.signedInAs(person)),
      bringRepositoryProvider.overrideWithValue(bring),
    ],
  );
  addTearDown(container.dispose);
  container
    ..listen(bringListProvider(bring.eventId), (_, _) {})
    ..listen(shownBringListProvider(bring.eventId), (_, _) {})
    ..listen(bringControllerProvider(bring.eventId), (_, _) {});
  await container.read(bringListProvider(bring.eventId).future);
  return container;
}

void main() {
  late FakeBringRepository bring;
  late ProviderContainer container;

  BringList shown() =>
      container.read(shownBringListProvider(bring.eventId)).requireValue;
  List<String> order() => [for (final s in shown().slots) s.id];
  String? holder(String id) =>
      shown().slots.singleWhere((s) => s.id == id).claimedBy;
  BringController controller() =>
      container.read(bringControllerProvider(bring.eventId).notifier);

  group('claim', () {
    setUp(() async {
      bring = dinner(jordan);
      container = await bringContainer(jordan, bring);
    });

    test('shows at once, keeps every tile where it was, then takes the '
        'saved claim', () async {
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      bring.hold = Completer();

      final outcome = controller().claim('salad');
      expect(holder('salad'), jordan.id);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      expect(shown().mine?.id, 'salad');

      bring.hold!.complete();
      expect(await outcome, isNull);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      final saved = shown().slots.singleWhere((s) => s.id == 'salad');
      expect(saved.claimedBy, jordan.id);
      expect(saved.claimedAt, isNotNull);
      expect(bring.claims, 1);
    });

    test('one a friend won first is read again with the tiles in place, '
        'with their name on it', () async {
      // Alex claimed the salad after Jordan's list was read.
      final at = bring.slots.indexWhere((s) => s.id == 'salad');
      bring.slots[at] = bring.slots[at].claimedAs(alex.id);

      expect(await controller().claim('salad'), BringProblem.taken);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      expect(holder('salad'), alex.id);
      expect(shown().mine, isNull);
      expect(bring.loads, 2);
    });

    test('a server not reached puts the tile back', () async {
      bring.nextError = BringProblem.unreachable;

      expect(await controller().claim('salad'), BringProblem.unreachable);
      expect(holder('salad'), isNull);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      expect(bring.loads, 1);
    });

    testWidgets('one that runs past the give-up time is not reached, and the '
        'tile goes back', (tester) async {
      bring = dinner(jordan);
      container = await bringContainer(jordan, bring);
      bring.hold = Completer();
      BringProblem? outcome;
      var done = false;
      unawaited(
        controller().claim('salad').then((problem) {
          outcome = problem;
          done = true;
        }),
      );

      await tester.pump(LoadingTiming.giveUpAfter - const Duration(seconds: 1));
      expect(done, isFalse);
      expect(holder('salad'), jordan.id);

      await tester.pump(const Duration(seconds: 1));
      expect(done, isTrue);
      expect(outcome, BringProblem.unreachable);
      expect(holder('salad'), isNull);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      bring.hold!.complete();
    });
  });

  group('undo', () {
    setUp(() async {
      bring = dinner(jordan);
      final at = bring.slots.indexWhere((s) => s.id == 'salad');
      bring.slots[at] = bring.slots[at].claimedAs(jordan.id);
      container = await bringContainer(jordan, bring);
    });

    test('opens yours at once, where it is', () async {
      expect(order(), ['salad', 'rolls', 'cake', 'pie']);
      bring.hold = Completer();

      final outcome = controller().undo('salad');
      expect(holder('salad'), isNull);
      expect(order(), ['salad', 'rolls', 'cake', 'pie']);

      bring.hold!.complete();
      expect(await outcome, isNull);
      expect(holder('salad'), isNull);
      expect(shown().canClaim, isTrue);
      expect(bring.undos, 1);
    });

    test('one that didn\'t save gives you the claim back', () async {
      bring.nextError = BringProblem.unreachable;

      expect(await controller().undo('salad'), BringProblem.unreachable);
      expect(holder('salad'), jordan.id);
    });
  });

  group('remove', () {
    setUp(() async {
      bring = dinner(sam);
      container = await bringContainer(sam, bring);
    });

    test('takes the tile off at once', () async {
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      bring.hold = Completer();

      final outcome = controller().remove('salad');
      expect(order(), ['rolls', 'cake', 'pie']);

      bring.hold!.complete();
      expect(await outcome, isNull);
      expect(order(), ['rolls', 'cake', 'pie']);
      expect(bring.slots.any((s) => s.id == 'salad'), isFalse);
      expect(bring.removes, 1);
    });

    test('one that didn\'t save puts the tile back where it was', () async {
      bring.nextError = BringProblem.unreachable;

      expect(await controller().remove('cake'), BringProblem.unreachable);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
    });
  });

  group('add', () {
    setUp(() async {
      bring = dinner(jordan);
      container = await bringContainer(jordan, bring);
    });

    test('shows the new thing at the end once it saved', () async {
      bring.hold = Completer();

      final outcome = controller().add('  Wine ');
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);

      bring.hold!.complete();
      expect(await outcome, isNull);
      expect(order(), ['rolls', 'salad', 'cake', 'pie', 'new-1']);
      expect(shown().slots.last.label, 'Wine');
      expect(shown().slots.last.isOpen, isTrue);
      expect(bring.adds, 1);
    });

    test('goes after the tiles a claim left where they were', () async {
      await controller().claim('cake');
      expect(await controller().add('Wine'), isNull);
      expect(order(), ['rolls', 'salad', 'cake', 'pie', 'new-1']);
    });

    test('one that didn\'t save adds nothing', () async {
      bring.nextError = BringProblem.badLabel;

      expect(await controller().add('Wine'), BringProblem.badLabel);
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
    });
  });

  group('the pull down', () {
    setUp(() async {
      bring = dinner(jordan);
      container = await bringContainer(jordan, bring);
    });

    test('reads again, puts the list back in order and clears the changes '
        'on screen', () async {
      await controller().claim('cake');
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      expect(container.read(bringControllerProvider(bring.eventId)), isNotNull);

      final list = await controller().refresh();
      expect(
        [for (final s in list.slots) s.id],
        ['cake', 'rolls', 'salad', 'pie'],
      );
      expect(container.read(bringControllerProvider(bring.eventId)), isNull);
      expect(order(), ['cake', 'rolls', 'salad', 'pie']);
    });

    test('one that fails throws and leaves the list on screen', () async {
      await controller().claim('cake');
      bring.loadError = BringProblem.unreachable;

      await expectLater(
        controller().refresh(),
        throwsA(const BringFailure(BringProblem.unreachable)),
      );
      expect(order(), ['rolls', 'salad', 'cake', 'pie']);
      expect(holder('cake'), jordan.id);
    });
  });
}
