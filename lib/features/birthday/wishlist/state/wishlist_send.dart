import 'dart:async';

import '../../../../core/theme/theme.dart';
import '../data/wishlist_repository.dart';

/// Runs one wishlist change against the server: null once it saved, or
/// the problem to word. A change that runs past `LoadingTiming.giveUpAfter`
/// is unreachable.
Future<WishlistProblem?> sendWishChange(Future<void> Function() send) async {
  try {
    await send().timeout(LoadingTiming.giveUpAfter);
    return null;
  } on WishlistFailure catch (failure) {
    return failure.problem;
  } on TimeoutException {
    return WishlistProblem.unreachable;
  }
}
