import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'data/wishlist_repository.dart';

/// Says why a claim or an Undo on a friend's wishlist didn't happen, as a
/// toast.
///
/// One that couldn't reach the server gets the problem toast with Retry,
/// which runs [retry]. A friend's claim that got there first, or a wish
/// that was removed, is the list having moved on, which the screen already
/// shows as it was read again: that is said once, with nothing to tap, as
/// the bring list says it. A plan that closed shows its own way back.
void sayWishProblem(
  ToastController? toasts,
  AppLocalizations strings,
  WishlistProblem problem, {
  required VoidCallback retry,
}) {
  final message = switch (problem) {
    WishlistProblem.taken => AppToastMessage.confirm(
      strings.wishlistTakenFirst,
    ),
    WishlistProblem.wishNotFound => AppToastMessage.confirm(
      strings.wishlistWishGone,
    ),
    WishlistProblem.planNotFound => null,
    WishlistProblem.refused || WishlistProblem.unreachable =>
      AppToastMessage.problem(strings.wishlistClaimFailed, onRetry: retry),
  };
  if (message != null) toasts?.show(message);
}
