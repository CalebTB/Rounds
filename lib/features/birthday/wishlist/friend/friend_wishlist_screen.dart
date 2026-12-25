import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/clock/freshness.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../event/event_tab.dart';
import '../../birthday_failure.dart';
import '../../birthday_providers.dart';
import '../data/wishlist_repository.dart';
import '../state/plan_wishlist_controller.dart';
import '../state/wishlist_providers.dart';
import 'friend_wishlist_page.dart';

/// A friend's wishlist (V2BdayWish, Builds 3), pushed over their birthday
/// plan from its Wishlist row (`birthdayWishlistPath`), keeping the tab
/// bar (Motion 10), its back button naming the plan: "‹ Priya's
/// birthday".
///
/// Its first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). A plan the caller can't
/// read any more, closed or never theirs, gets the way back. Pull down to
/// read it again; it is read again when the app comes back to the front or
/// the day turns (`freshnessProvider`), as the plan is.
class FriendWishlistScreen extends ConsumerWidget {
  const FriendWishlistScreen({super.key, required this.planId});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final tab = EventTab.of(context);
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(planWishlistProvider(planId)),
    );
    final plan = ref.watch(birthdayPlanProvider(planId));
    final wishes = ref.watch(shownPlanWishlistProvider(planId));
    final name = plan.value?.personName;
    final parent = name == null
        ? tab.title(strings)
        : strings.birthdayPlanTitle(name);

    void goBack() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(tab.root);
      }
    }

    void retry() {
      ref.invalidate(birthdayPlanProvider(planId));
      ref.invalidate(planWishlistProvider(planId));
    }

    final error = wishes.hasValue ? plan.error : wishes.error ?? plan.error;
    return AppScreen(
      topBar: AppTopBar.pushed(parentTitle: parent, onBack: goBack),
      body: LoadView(
        hasContent: plan.hasValue && wishes.hasValue,
        failed:
            (plan.hasError && !plan.hasValue) ||
            (wishes.hasError && !wishes.hasValue),
        working: plan.isLoading || wishes.isLoading,
        onRefresh: () async {
          await Future.wait([
            ref.refresh(planWishlistProvider(planId).future),
            ref.refresh(birthdayPlanProvider(planId).future),
          ]);
        },
        content: (context) => FriendWishlistPage(
          planId: planId,
          personName: plan.requireValue.personName,
          wishes: wishes.requireValue,
        ),
        loading: (context) => Padding(
          padding: const EdgeInsets.all(AppSpacing.space4),
          child: SkeletonList(
            rows: 3,
            semanticLabel: strings.wishlistLoadingLabel,
          ),
        ),
        failure: (context, {required onRetry, required retrying}) =>
            AppCenteredBody(
              child: _isGone(error)
                  ? ErrorState.wayBack(
                      title: strings.wishlistGoneTitle,
                      message: strings.wishlistGoneMessage,
                      backLabel: strings.wishlistGoneBack(parent),
                      onBack: goBack,
                    )
                  : ErrorState(
                      title: strings.wishlistLoadFailedTitle,
                      message: strings.wishlistLoadFailedMessage,
                      retrying: retrying,
                      onRetry: onRetry,
                    ),
            ),
        onRetry: retry,
      ),
    );
  }

  /// Whether [error] says the plan can't be read any more.
  static bool _isGone(Object? error) => switch (error) {
    WishlistFailure(problem: WishlistProblem.planNotFound) => true,
    BirthdayFailure(problem: BirthdayProblem.notFound) => true,
    _ => false,
  };
}
