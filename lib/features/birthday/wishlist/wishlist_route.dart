import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/push_page.dart';
import 'friend/friend_wishlist_screen.dart';

/// The part of [birthdayWishlistPath] after the birthday plan's path.
const birthdayWishlistSegment = 'wishlist';

/// A friend's wishlist (V2BdayWish, bday-2), pushed over their birthday
/// plan in [tabRoot] from the plan's Wishlist row, keeping the tab bar
/// (Motion 10). Its back button reads "Priya's birthday".
String birthdayWishlistPath(String tabRoot, String planId) =>
    '${AppRoutes.birthdayPlan(tabRoot, planId)}/$birthdayWishlistSegment';

/// A friend's wishlist's route: the `wishlist` segment under the birthday
/// plan's path (`AppRoutes.birthdayPlanPattern`) in the tab it was opened
/// in, pushed keeping the tab bar (Motion 10).
///
/// The plan page's route lists it among its `routes`
/// (`lib/core/navigation/app_tabs.dart`), beside signing's.
GoRoute birthdayWishlistRoute() => GoRoute(
  path: birthdayWishlistSegment,
  pageBuilder: (context, state) => pushPage(
    state,
    FriendWishlistScreen(
      planId: state.pathParameters[AppRoutes.planIdParameter]!,
    ),
  ),
);
