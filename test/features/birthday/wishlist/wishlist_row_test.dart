// bday-2, Part B: the plan's Wishlist row (V2BdayPlan, V2BdayPlanAfter).
// Done when 6: it counts the wishes and the taken ones, says when there
// are none, opens the friend's wishlist, and shows a claim made there.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/wishlist/data/wishlist_repository.dart';
import 'package:rounds/features/birthday/wishlist/friend/friend_wishlist_screen.dart';
import 'package:rounds/features/birthday/wishlist/wishlist_row.dart';

import '../../../support/fake_birthday_repository.dart';
import '../../../support/fake_wishlist_repository.dart';
import '../../../support/router_path.dart';
import 'wishlist_kit.dart';

void main() {
  testWidgets('reads Wishlist · 5 things · 2 taken, as V2BdayPlan', (
    tester,
  ) async {
    await pumpWishlist(tester, wishlists: boardsFake(), at: planPath);

    expect(find.byType(WishlistRow), findsOneWidget);
    expect(find.text('Wishlist'), findsOneWidget);
    expect(find.text('5 things · 2 taken'), findsOneWidget);
  });

  testWidgets('with no wishes, says Priya hasn’t added any yet', (
    tester,
  ) async {
    final wishes = boardsFake();
    wishes.lists[BdayPeople.priya] = [];
    await pumpWishlist(tester, wishlists: wishes, at: planPath);

    expect(find.text('Priya hasn’t added any yet.'), findsOneWidget);
  });

  testWidgets('one wish reads 1 thing', (tester) async {
    final wishes = boardsFake();
    wishes.lists[BdayPeople.priya] = [priyaWishes.first];
    await pumpWishlist(tester, wishlists: wishes, at: planPath);

    expect(find.text('1 thing · 0 taken'), findsOneWidget);
  });

  testWidgets('opens the wishlist over the plan, and a claim there counts '
      'on the row once back', (tester) async {
    await pumpWishlist(tester, wishlists: boardsFake(), at: planPath);

    await tester.tap(find.byType(WishlistRow));
    await tester.pumpAndSettle();
    expect(find.byType(FriendWishlistScreen), findsOneWidget);
    expect(routerPath(tester), wishlistPath);

    await tester.tap(find.text('Claim').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Priya’s birthday'));
    await tester.pumpAndSettle();

    expect(find.text('5 things · 3 taken'), findsOneWidget);
  });

  testWidgets('a read that fails says so on the row', (tester) async {
    final wishes = boardsFake()
      ..readFailure = const WishlistFailure(WishlistProblem.unreachable);
    await pumpWishlist(tester, wishlists: wishes, at: planPath);

    expect(
      find.text('Couldn’t load it. Open it to try again.'),
      findsOneWidget,
    );
  });

  test('the line counts every claim, the reader’s among them', () {
    final line = wishlistRowLine(strings, priyaPlan(), [
      for (final (i, state) in [
        WishState.open,
        WishState.taken,
        WishState.yours,
      ].indexed)
        PlanWish(wish: priyaWishes[i], state: state),
    ]);
    expect(line, '3 things · 2 taken');
  });
}
