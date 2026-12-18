// bday-2, Part B: a friend's wishlist (V2BdayWish), from Priya's plan.
// Done when 3 (claim with Motion 20, "You're getting this" with Undo,
// another friend sees Taken with no name) and 5 (the owner never reads a
// claim, on the server's side through the fake), on fakes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wish_tile.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wishlist_screen.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_link_opener.dart';
import '../../../support/fake_wishlist_repository.dart';
import 'wishlist_kit.dart';

/// The tile of the wish named [name].
Finder tileOf(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(FriendWishTile));

/// [finder] inside the tile of [name].
Finder inTile(String name, Finder finder) =>
    find.descendant(of: tileOf(name), matching: finder);

Future<void> tapIn(WidgetTester tester, String wish, String label) async {
  await tester.tap(inTile(wish, find.text(label)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows Priya’s wishlist as V2BdayWish draws it', (tester) async {
    await pumpWishlist(tester, wishlists: boardsFake());

    expect(find.byType(FriendWishlistScreen), findsOneWidget);
    expect(find.text('Priya’s birthday'), findsOneWidget);
    expect(find.text('Priya’s wishlist'), findsOneWidget);
    expect(
      find.text(
        'Claim one so nobody doubles up. Priya never sees who claimed what.',
      ),
      findsOneWidget,
    );
    expect(find.byType(FriendWishTile), findsNWidgets(5));
    for (final open in ['Stand mixer', 'Trail shoes', 'Plant pot']) {
      expect(inTile(open, find.text('Claim')), findsOneWidget);
    }
    expect(inTile('Cookbook', find.text('Taken')), findsOneWidget);
    expect(inTile('Film camera', find.text('You’re getting this')), findsOne);
    expect(inTile('Film camera', find.text('Undo')), findsOneWidget);
    expect(find.text('example.com'), findsNWidgets(5));
    // Nobody's name is on a taken wish.
    expect(find.textContaining('Marcus'), findsNothing);
  });

  testWidgets('Claim shows You’re getting this at once and saves behind; '
      'Undo gives it back', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes);

    await tester.tap(inTile('Trail shoes', find.text('Claim')));
    await tester.pump();
    expect(
      inTile('Trail shoes', find.text('You’re getting this')),
      findsOneWidget,
    );
    await tester.pumpAndSettle();
    expect(wishes.writes, ['claim']);
    expect(
      wishes.claims[(BdayPeople.priyaPlan, BdayWishes.trailShoes)],
      BdayPeople.caleb,
    );
    expect(inTile('Trail shoes', find.text('Claim')), findsNothing);

    await tapIn(tester, 'Trail shoes', 'Undo');
    expect(wishes.writes, ['claim', 'unclaim']);
    expect(
      wishes.claims.containsKey((BdayPeople.priyaPlan, BdayWishes.trailShoes)),
      isFalse,
    );
    expect(inTile('Trail shoes', find.text('Claim')), findsOneWidget);
  });

  testWidgets('a friend can claim more than one, and the tiles keep their '
      'places', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes);
    final before = tester.getTopLeft(tileOf('Plant pot'));

    await tapIn(tester, 'Trail shoes', 'Claim');
    await tapIn(tester, 'Plant pot', 'Claim');

    expect(find.text('You’re getting this'), findsNWidgets(3));
    expect(tester.getTopLeft(tileOf('Plant pot')), before);
  });

  testWidgets('another friend sees Caleb’s claim as Taken, with no name', (
    tester,
  ) async {
    final wishes = boardsFake(caller: BdayPeople.dana);
    await pumpWishlist(tester, wishlists: wishes, caller: BdayPeople.dana);

    expect(inTile('Film camera', find.text('Taken')), findsOneWidget);
    expect(inTile('Cookbook', find.text('Taken')), findsOneWidget);
    expect(find.text('You’re getting this'), findsNothing);
    expect(find.text('Undo'), findsNothing);
    expect(find.textContaining('Caleb'), findsNothing);
  });

  testWidgets('a claim a friend got to first reads Taken, and a toast says '
      'so', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes);
    // Marcus claims the trail shoes while Caleb has the list open.
    wishes.claims[(BdayPeople.priyaPlan, BdayWishes.trailShoes)] =
        BdayPeople.marcus;

    await tester.tap(inTile('Trail shoes', find.text('Claim')));
    await showToast(tester);

    expect(inTile('Trail shoes', find.text('Taken')), findsOneWidget);
    expect(find.text('Someone else claimed that one first.'), findsOneWidget);
  });

  testWidgets('a claim that can’t reach the server goes back to Claim, with '
      'Retry', (tester) async {
    final wishes = boardsFake()
      ..failure = const WishlistFailure(WishlistProblem.unreachable);
    await pumpWishlist(tester, wishlists: wishes);

    await tapIn(tester, 'Trail shoes', 'Claim');

    expect(inTile('Trail shoes', find.text('Claim')), findsOneWidget);
    expect(find.text('Couldn’t save your claim.'), findsOneWidget);

    wishes.failure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(
      inTile('Trail shoes', find.text('You’re getting this')),
      findsOneWidget,
    );
  });

  testWidgets('a wish removed before the claim reached the server leaves the '
      'list, and a toast says so', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes);
    wishes.lists[BdayPeople.priya]!.removeWhere(
      (wish) => wish.id == BdayWishes.plantPot,
    );

    await tester.tap(inTile('Plant pot', find.text('Claim')));
    await showToast(tester);

    expect(find.text('Plant pot'), findsNothing);
    expect(find.text('That one isn’t on the list any more.'), findsOneWidget);
  });

  testWidgets('a tap on a tile opens its link in the browser', (tester) async {
    final links = FakeLinkOpener();
    await pumpWishlist(tester, wishlists: boardsFake(), links: links);

    await tester.tap(find.text('Cookbook'));
    await tester.pumpAndSettle();

    expect(links.opened, [Uri.parse('https://example.com/cookbook')]);
  });

  testWidgets('with no wishes, says Priya hasn’t added any yet', (
    tester,
  ) async {
    final wishes = boardsFake();
    wishes.lists[BdayPeople.priya] = [];
    await pumpWishlist(tester, wishlists: wishes);

    expect(find.text('Priya hasn’t added any yet.'), findsOneWidget);
    expect(find.byType(FriendWishTile), findsNothing);
  });

  testWidgets('a plan Caleb can’t read any more shows the way back', (
    tester,
  ) async {
    final wishes = boardsFake()
      ..readFailure = const WishlistFailure(WishlistProblem.planNotFound);
    await pumpWishlist(tester, wishlists: wishes);

    expect(find.text('This plan has closed'), findsOneWidget);
    await tester.tap(find.text('Back to Priya’s birthday'));
    await tester.pumpAndSettle();
    expect(find.byType(PlanStandIn), findsOneWidget);
  });

  testWidgets('a first read that fails offers Try again', (tester) async {
    final wishes = boardsFake()
      ..readFailure = const WishlistFailure(WishlistProblem.unreachable);
    await pumpWishlist(tester, wishlists: wishes);

    expect(find.text('Couldn’t load the wishlist'), findsOneWidget);
    wishes.readFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(FriendWishTile), findsNWidgets(5));
  });

  testWidgets('Back names the plan and goes to it', (tester) async {
    await pumpWishlist(tester, wishlists: boardsFake());

    await tester.tap(find.text('Priya’s birthday'));
    await tester.pumpAndSettle();

    expect(find.byType(PlanStandIn), findsOneWidget);
  });

  testWidgets('with Reduce Motion, Claim still lands', (tester) async {
    final wishes = boardsFake();
    await pumpWishlist(tester, wishlists: wishes, reduceMotion: true);

    await tapIn(tester, 'Trail shoes', 'Claim');

    expect(
      inTile('Trail shoes', find.text('You’re getting this')),
      findsOneWidget,
    );
  });

  testWidgets('at the largest text on a small phone nothing is cut off', (
    tester,
  ) async {
    await pumpWishlist(
      tester,
      wishlists: boardsFake(),
      width: 320,
      textScale: 2,
    );

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Plant pot'), 200);
    expect(tester.takeException(), isNull);
  });
}
