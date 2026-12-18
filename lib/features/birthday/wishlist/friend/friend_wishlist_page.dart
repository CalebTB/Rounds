import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../santa/screen/wish_link_opening.dart';
import '../../chip_in/chip_in_route.dart';
import '../../sign/birthday_sign_route.dart';
import '../data/wishlist_repository.dart';
import '../state/plan_wishlist_controller.dart';
import '../wishlist_problem_words.dart';
import 'friend_wish_tile.dart';

/// A friend's wishlist in one scroll (V2BdayWish): "Priya's wishlist" in
/// `title-1`, `space-2` under the top bar and `space-1` in from the
/// margins, "Claim one so nobody doubles up. Priya never sees who claimed
/// what." in `footnote` and `text-muted` under it, then the wishes as
/// tiles two per row, `space-4` under the line, in Priya's order. With
/// no wishes, the line says she hasn't added any yet.
///
/// A tile opens its link in the browser; Claim and Undo show at once and
/// save behind (Motion 20). One that didn't save says so in a toast:
/// Retry when it couldn't reach the server, or what happened when the
/// list had moved on, a friend's claim getting there first. The plan's
/// chip-in's gift reads "The group's chip-in" (bday-3), which opens the
/// chip-in over the plan in the same tab.
class FriendWishlistPage extends ConsumerWidget {
  const FriendWishlistPage({
    super.key,
    required this.planId,
    required this.personName,
    required this.wishes,
  });

  final String planId;
  final String personName;
  final List<PlanWish> wishes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final controller = ref.read(
      planWishlistControllerProvider(planId).notifier,
    );

    Future<void> change(Future<WishlistProblem?> Function() send) async {
      final toasts = ToastHost.maybeOf(context);
      final problem = await send();
      if (problem == null) return;
      sayWishProblem(
        toasts,
        strings,
        problem,
        retry: () => unawaited(change(send)),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space1,
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space1,
                ),
                child: Semantics(
                  header: true,
                  child: WidestWordFits(
                    child: Text(
                      strings.wishlistFriendTitle(personName),
                      style: AppTextStyles.title1.copyWith(color: c.text),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                ),
                child: Text(
                  wishes.isEmpty
                      ? strings.wishlistNoneYet(personName)
                      : strings.wishlistFriendNote(personName),
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
              if (wishes.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space4),
                  child: AppTileGrid(
                    semanticLabel: strings.wishlistFriendTitle(personName),
                    tiles: [
                      for (final it in wishes)
                        FriendWishTile(
                          key: ValueKey(it.wish.id),
                          wish: it,
                          onOpen: () => unawaited(
                            openWishLink(context, ref, it.wish.uri),
                          ),
                          onClaim: () => unawaited(
                            change(() => controller.claim(it.wish.id)),
                          ),
                          onUndo: () => unawaited(
                            change(() => controller.unclaim(it.wish.id)),
                          ),
                          onOpenChipIn: () => unawaited(
                            context.push(
                              chipInLocation(
                                birthdayTabRoot(
                                  GoRouterState.of(context).matchedLocation,
                                ),
                                planId,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
