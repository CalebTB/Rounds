import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/wishlist_repository.dart';
import '../data/wishlist_repository_provider.dart';
import 'wishlist_providers.dart';
import 'wishlist_send.dart';

/// A birthday plan's wishlist as the friend's screen and the plan's row
/// show it, by the plan's id, while it differs from the last read: claims
/// and Undos still saving. Null while they show [planWishlistProvider]'s
/// list as it is; every read of that list puts it back to null.
final planWishlistControllerProvider = NotifierProvider.autoDispose
    .family<PlanWishlistController, List<PlanWish>?, String>(
      PlanWishlistController.new,
    );

/// A plan's wishlist as the screen and the row show it:
/// [planWishlistProvider]'s, with [planWishlistControllerProvider]'s
/// changes in place.
final shownPlanWishlistProvider = Provider.autoDispose
    .family<AsyncValue<List<PlanWish>>, String>((ref, planId) {
      final read = ref.watch(planWishlistProvider(planId));
      final shown = ref.watch(planWishlistControllerProvider(planId));
      return shown == null ? read : AsyncData(shown);
    });

/// Claims and Undos on [planId]'s wishlist (Builds 3, Motion 20: "It moves
/// the moment you tap and saves behind it").
///
/// Each shows at once and returns null once it saved, or the problem to
/// word. When the server says the list on screen is out of date (a friend
/// claimed it first, the wish was removed, the plan closed), the list is
/// read again, so a wish a friend won reads Taken. Anything else puts the
/// wish back as it was. Tiles keep their places throughout (Decided 5).
class PlanWishlistController extends Notifier<List<PlanWish>?> {
  PlanWishlistController(this.planId);

  final String planId;

  @override
  List<PlanWish>? build() {
    ref.watch(planWishlistProvider(planId));
    return null;
  }

  List<PlanWish>? get _shown =>
      state ?? ref.read(planWishlistProvider(planId)).value;

  WishlistRepository get _wishes => ref.read(wishlistRepositoryProvider);

  /// Claims [wishId] for the signed-in friend.
  Future<WishlistProblem?> claim(String wishId) =>
      _change(wishId, WishState.yours, () => _wishes.claim(planId, wishId));

  /// Gives back the signed-in friend's claim on [wishId].
  Future<WishlistProblem?> unclaim(String wishId) =>
      _change(wishId, WishState.open, () => _wishes.unclaim(planId, wishId));

  Future<WishlistProblem?> _change(
    String wishId,
    WishState to,
    Future<void> Function() send,
  ) async {
    final before = _find(wishId);
    if (before == null) return WishlistProblem.wishNotFound;
    _put(PlanWish(wish: before.wish, state: to));
    final problem = await sendWishChange(send);
    // Its screen may have gone meanwhile, and this with it.
    if (problem == null || !ref.mounted) return problem;
    if (_outOfDate.contains(problem)) {
      ref.invalidate(planWishlistProvider(planId));
    } else {
      _put(before);
    }
    return problem;
  }

  static const _outOfDate = {
    WishlistProblem.taken,
    WishlistProblem.wishNotFound,
    WishlistProblem.planNotFound,
  };

  PlanWish? _find(String wishId) {
    for (final it in _shown ?? const <PlanWish>[]) {
      if (it.wish.id == wishId) return it;
    }
    return null;
  }

  void _put(PlanWish changed) {
    final list = _shown;
    if (list == null) return;
    state = [
      for (final it in list) it.wish.id == changed.wish.id ? changed : it,
    ];
  }
}
