import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock/freshness.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../event/event_tab.dart';
import '../birthday_models.dart';
import 'data/wishlist_repository.dart';
import 'state/plan_wishlist_controller.dart';
import 'state/wishlist_providers.dart';
import 'wishlist_route.dart';

/// The birthday plan's Wishlist row (V2BdayPlan, V2BdayPlanAfter, Builds
/// 6), drawn as the Group card row is: a `surface` section with the
/// `outline` edge (`radius-md`, `space-4` inside), the list on a `bg`
/// `avatar-sm` square with `radius-xs` corners, `space-3` before
/// "Wishlist" in `headline` over its line in `footnote` and `text-muted`,
/// and the chevron in `text-subtle` at the end.
///
/// Its line counts the wishes and how many are claimed, yours among them:
/// "5 things · 2 taken", before and after the day; with none, "Priya
/// hasn't added any yet." It opens the friend's wishlist
/// (`birthdayWishlistPath`) inside the tab the plan is in (Motion 10), and
/// shows a claim made there as soon as it is made. It is read again when
/// the app comes back to the front or the day turns, as the plan is.
class WishlistRow extends ConsumerWidget {
  const WishlistRow({super.key, required this.plan});

  final BirthdayPlan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(planWishlistProvider(plan.id)),
    );
    final wishes = ref.watch(shownPlanWishlistProvider(plan.id));
    final line = switch (wishes) {
      AsyncValue(value: final list?) => wishlistRowLine(strings, plan, list),
      AsyncValue(hasError: true) => strings.wishlistRowFailed,
      _ => '',
    };
    final tab = EventTab.of(context);
    return AppCard(
      kind: AppCardKind.section,
      onTap: () =>
          unawaited(context.push(birthdayWishlistPath(tab.root, plan.id))),
      semanticLabel: line.isEmpty
          ? strings.wishlistRowTitle
          : '${strings.wishlistRowTitle}. $line',
      child: ExcludeSemantics(
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(AppRadii.radiusXs),
              ),
              child: SizedBox(
                width: AppSizes.avatarSm,
                height: AppSizes.avatarSm,
                child: Center(
                  child: AppIcon(
                    AppIcons.wishlist,
                    size: AppSizes.iconSm,
                    color: c.text,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.wishlistRowTitle,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                  // Held while the list is read, so the row keeps its
                  // height when the line comes.
                  Text(
                    line,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            AppIcon(
              AppIcons.chevronForward,
              size: AppSizes.iconSm,
              color: c.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}

/// The Wishlist row's line for [plan]'s [wishes] (Builds 6): how many, and
/// how many are claimed by anyone, the reader included. The chip-in's gift
/// isn't counted as taken, as V2BdayPlan reads (bday-3, Builds 8).
String wishlistRowLine(
  AppLocalizations strings,
  BirthdayPlan plan,
  List<PlanWish> wishes,
) {
  if (wishes.isEmpty) return strings.wishlistNoneYet(plan.personName);
  final taken = wishes
      .where((it) => it.state == WishState.taken || it.state == WishState.yours)
      .length;
  return strings.wishlistRowLine(wishes.length, taken);
}
