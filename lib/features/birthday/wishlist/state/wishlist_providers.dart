import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_providers.dart';
import '../data/wishlist_repository.dart';
import '../data/wishlist_repository_provider.dart';

/// The signed-in person's own wishlist, in their order, read again for
/// whoever signs in next (Builds 1).
final myWishlistProvider = FutureProvider.autoDispose<List<Wish>>((ref) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  return ref.watch(wishlistRepositoryProvider).mine();
});

/// A birthday plan's wishlist as the signed-in friend reads it, by the
/// plan's id: each wish open, taken or theirs (Builds 3 and 6).
final planWishlistProvider = FutureProvider.autoDispose
    .family<List<PlanWish>, String>((ref, planId) {
      ref.watch(currentPersonProvider.select((person) => person?.id));
      return ref.watch(wishlistRepositoryProvider).forPlan(planId);
    });
