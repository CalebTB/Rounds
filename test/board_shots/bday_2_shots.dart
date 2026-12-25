// Birthday piece 2 · The wishlist (the join): Casey's wishlist from her
// birthday plan in The Usuals as Sam, a friend, sees it two weeks out, and
// Sam's own profile with his wishlist. As in bday-1's shots, the boards'
// Priya is Casey, the boards' Marcus is Morgan and the boards' "You" is Sam.
// The plan's Wishlist row is in bday-1's V2BdayPlan and V2BdayPlanAfter
// shots, and Your wishlist under Birthday cards in its V2BdayYouCards.
//
// From bday-3 the Stand mixer is Jordan's gift chip-in (bday-1's shots put
// it on the plan), so it reads "The group's chip-in", as the board does.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/wishlist/wishlist_row.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../features/you/you_test_kit.dart' show openYouFromHome;
import '../support/app_harness.dart';
import '../support/fake_wishlist_repository.dart';
import 'bday_1_shots.dart' show caseysPlanTwoWeeksOut, tapShown;
import 'board_shot.dart';
import 'board_world.dart';

/// A friend's wishlist: Casey's, from her plan's Wishlist row, two weeks
/// out.
Future<void> _friendsWishlist(WidgetTester tester) async {
  await caseysPlanTwoWeeksOut().pump(tester);
  await tapShown(tester, strings.birthdayOpenPlan);
  final row = find.byType(WishlistRow);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Sam's profile in three groups (V2You), with Venmo and Cash App and his
/// three wishes.
Future<void> _yourWishlist(WidgetTester tester) async {
  final world = BoardWorld(moreGroups: true);
  world.money.putPayLinks(sam.id, const PayLinks(venmo: 'sam', cashApp: 'sam'));
  world.wishlists.lists[sam.id] = [...calebWishes];
  await world.pump(tester, withGroups: true);
  await openYouFromHome(tester);
}

final bday2Shots = [
  BoardShot(
    board: 'V2BdayWish',
    dark: 'DarkV2BdayWish',
    open: _friendsWishlist,
  ),
  BoardShot(
    board: 'V2BdayWishMine',
    dark: 'DarkV2BdayWishMine',
    open: _yourWishlist,
  ),
];
