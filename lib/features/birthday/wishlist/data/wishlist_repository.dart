import 'wishlist_models.dart';

export 'wishlist_failure.dart';
export 'wishlist_models.dart';

/// Everyone's wishlist, and friends' claims on it during a birthday plan
/// (bday-2). Only this knows `wishlist_items`, `wishlist_claims` and their
/// server functions.
///
/// The owner reads and writes their own list, and never a claim (Builds
/// 5). Friends read a list only through a plan they see, as [forPlan]
/// (Builds 2).
///
/// Every method throws a `WishlistFailure` when it doesn't work.
abstract interface class WishlistRepository {
  /// The signed-in person's own wishlist, in their order (newest at the
  /// end, Decided 4). The same whatever is claimed (Done when 5).
  Future<List<Wish>> mine();

  /// Adds a link to the end of the signed-in person's list.
  ///
  /// Throws refused for a link or name the server won't take, or an
  /// eleventh link (Done when 1).
  Future<Wish> add({required String url, String? name});

  /// Changes one of the signed-in person's links. A claim on it stays.
  ///
  /// Throws wishNotFound when it isn't theirs or is gone, and refused as
  /// [add] does.
  Future<Wish> change(String wishId, {required String url, String? name});

  /// Removes one of the signed-in person's links, and any claim on it,
  /// telling nobody (Builds 8). Nothing happens when it is already gone.
  Future<void> remove(String wishId);

  /// The wishlist of [planId]'s birthday person, with each wish's state for
  /// the signed-in friend (`plan_wishlist`), in its owner's order. Empty
  /// when they haven't added any yet.
  ///
  /// Throws planNotFound when the caller can't see the plan.
  Future<List<PlanWish>> forPlan(String planId);

  /// Claims [wishId] on [planId] for the signed-in friend (`claim_wish`).
  /// Claiming one already theirs does nothing.
  ///
  /// Throws planNotFound, wishNotFound, or taken when someone else has it.
  Future<void> claim(String planId, String wishId);

  /// Undoes the signed-in friend's claim on [wishId] in [planId]
  /// (`unclaim_wish`). Only their own claim; nothing happens when they
  /// have none.
  ///
  /// Throws planNotFound when the caller can't see the plan.
  Future<void> unclaim(String planId, String wishId);
}
