// bday-3, Part C: the chip-in's mark on a wish (Builds 8, Done when 6,
// Decided 8). On Priya's plan the Stand mixer is the group's chip-in, as
// V2BdayWish draws it: it reads "The group's chip-in" in place of Claim,
// opens the chip-in, can't be claimed, and isn't counted as taken on the
// plan's Wishlist row (V2BdayPlan: 5 things · 2 taken). On fakes; the
// server's side is supabase/tests/wishlist_chip_in_mark_test.sql.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_route.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wish_tile.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_wishlist_repository.dart';
import 'wishlist_kit.dart';

Finder tileOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(FriendWishTile));

Finder inTile(String name, Finder finder) =>
    find.descendant(of: tileOf(name), matching: finder);

FakeWishlistRepository chipInFake({String caller = BdayPeople.caleb}) =>
    FakeWishlistRepository.withChipIn(caller: () => caller);

/// Stands in for the chip-in under the plan: its route's segment, with
/// the tab root and plan it was opened for.
GoRoute chipInStandIn() => GoRoute(
  path: chipInSegment,
  builder: (context, state) =>
      Text('chip-in for ${state.matchedLocation}', textDirection: .ltr),
);

void main() {
  testWidgets('the Stand mixer reads The group’s chip-in in place of Claim, '
      'and the rest read as before', (tester) async {
    await pumpWishlist(tester, wishlists: chipInFake());

    expect(
      inTile('Stand mixer', find.text('The group’s chip-in')),
      findsOneWidget,
    );
    expect(inTile('Stand mixer', find.text('Claim')), findsNothing);
    expect(find.text('The group’s chip-in'), findsOneWidget);
    for (final open in ['Trail shoes', 'Plant pot']) {
      expect(inTile(open, find.text('Claim')), findsOneWidget);
    }
    expect(inTile('Cookbook', find.text('Taken')), findsOneWidget);
    expect(inTile('Film camera', find.text('You’re getting this')), findsOne);
  });

  testWidgets('it reads the same to a friend who had claimed it', (
    tester,
  ) async {
    final wishes = chipInFake(caller: BdayPeople.marcus);
    wishes.claims[(BdayPeople.priyaPlan, BdayWishes.standMixer)] =
        BdayPeople.marcus;
    await pumpWishlist(tester, wishlists: wishes, caller: BdayPeople.marcus);

    expect(
      inTile('Stand mixer', find.text('The group’s chip-in')),
      findsOneWidget,
    );
    expect(inTile('Stand mixer', find.text('Undo')), findsNothing);
  });

  testWidgets('a tap on it opens the chip-in over the plan, in Crew', (
    tester,
  ) async {
    final wishes = chipInFake();
    await pumpWishlist(
      tester,
      wishlists: wishes,
      planRoutes: [chipInStandIn()],
    );

    await tester.tap(inTile('Stand mixer', find.text('The group’s chip-in')));
    await tester.pumpAndSettle();

    final there = chipInLocation('/crew', BdayPeople.priyaPlan);
    expect(find.text('chip-in for $there'), findsOneWidget);
    expect(wishes.writes, isEmpty);
  });

  testWidgets('a screen reader hears it as a button for the wish', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpWishlist(tester, wishlists: chipInFake());

    expect(
      find.bySemanticsLabel(
        'The group’s chip-in for Stand mixer. Opens the '
        'chip-in.',
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('the plan’s Wishlist row doesn’t count it as taken', (
    tester,
  ) async {
    await pumpWishlist(tester, wishlists: chipInFake(), at: planPath);

    expect(find.text('5 things · 2 taken'), findsOneWidget);
  });

  testWidgets('a chip-in started while the list is open: Claim on the mixer '
      'is refused and the list reads it again', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes);
    // Jordan starts the chip-in for the mixer meanwhile.
    wishes.chipInLinks[BdayPeople.priyaPlan] =
        'https://www.example.com/stand-mixer/';

    await tester.tap(inTile('Stand mixer', find.text('Claim')));
    await tester.pumpAndSettle();

    expect(
      inTile('Stand mixer', find.text('The group’s chip-in')),
      findsOneWidget,
    );
    expect(
      wishes.claims.containsKey((BdayPeople.priyaPlan, BdayWishes.standMixer)),
      isFalse,
    );
  });

  testWidgets('at the largest text on a small phone nothing is cut off', (
    tester,
  ) async {
    await pumpWishlist(
      tester,
      wishlists: chipInFake(),
      width: 320,
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('The group’s chip-in'), findsOneWidget);
  });

  group('the match (Decided 8)', () {
    test('ignores the scheme, www, a trailing slash, spaces and case', () {
      const wish = 'https://example.com/stand-mixer';
      for (final link in [
        'https://example.com/stand-mixer',
        'http://example.com/stand-mixer',
        'example.com/stand-mixer',
        'www.example.com/stand-mixer/',
        ' HTTPS://WWW.Example.com/stand-mixer// ',
      ]) {
        expect(giftLinkKey(link), giftLinkKey(wish), reason: link);
      }
    });

    test('a different link doesn’t match', () {
      expect(
        giftLinkKey('https://example.com/stand-mixer-2'),
        isNot(giftLinkKey('https://example.com/stand-mixer')),
      );
      expect(
        giftLinkKey('https://shop.example.com/stand-mixer'),
        isNot(giftLinkKey('https://example.com/stand-mixer')),
      );
    });

    test('the fake refuses a claim on the chip-in’s gift as taken', () async {
      final wishes = chipInFake();
      await expectLater(
        wishes.claim(BdayPeople.priyaPlan, BdayWishes.standMixer),
        throwsA(
          isA<WishlistFailure>().having(
            (it) => it.problem,
            'problem',
            WishlistProblem.taken,
          ),
        ),
      );
    });

    test('no chip-in link, no mark', () async {
      final wishes = boardsFake();
      final states = {
        for (final it in await wishes.forPlan(BdayPeople.priyaPlan))
          it.wish.id: it.state,
      };
      expect(states.values, isNot(contains(WishState.chipIn)));
    });
  });
}
