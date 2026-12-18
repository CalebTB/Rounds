import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/limits_providers.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../data/wishlist_repository.dart';
import '../state/my_wishlist_controller.dart';
import '../state/wishlist_providers.dart';
import 'wish_link_sheet.dart';

/// Your wishlist on your profile (V2BdayWishMine, Builds 1): "YOUR
/// WISHLIST" in `overline`, the links as tiles two per row with "Add a
/// link" at the end of the same grid, and "Friends can claim one before
/// your birthday. You never see who claimed what." under them in
/// `footnote` and `text-muted`, `space-2` apart, `space-1` in from the
/// sides, as Secret Santa's wish list is (Decided 2).
///
/// One list for every group (Builds 2). Up to `wish_links_max_count` links
/// (Decided 3): Add a link goes once the list is full. A tile's cross
/// removes it at once, and it comes back with a problem toast if that
/// didn't save; a tap on the tile opens the sheet that changes it; a new
/// or changed link shows once it saved. The list looks the same whatever
/// friends have claimed: it is never told (Builds 5).
///
/// Nothing shows while it is first read; a read that fails says so, with
/// Try again.
class YourWishlist extends ConsumerWidget {
  const YourWishlist({super.key, this.padding = EdgeInsets.zero});

  /// Round the section, when it shows.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final wishes = ref.watch(shownMyWishlistProvider);
    final list = wishes.value;
    if (list == null && !wishes.hasError) return const SizedBox.shrink();
    final max = ref.watch(santaLimitsProvider).value?.links;
    final controller = ref.read(myWishlistControllerProvider.notifier);

    Future<void> save(Future<WishlistProblem?> Function() send) async {
      final toasts = ToastHost.maybeOf(context);
      final problem = await send();
      if (problem == null) return;
      toasts?.show(
        problem == WishlistProblem.refused
            ? AppToastMessage.confirm(strings.wishlistRefused)
            : AppToastMessage.problem(
                strings.wishlistSaveFailed,
                onRetry: () => unawaited(save(send)),
              ),
      );
    }

    bool hasLink(String url) =>
        (list ?? const <Wish>[]).any((wish) => wish.url == url);

    Future<void> addLink() async {
      final link = await showWishLinkSheet(context, hasLink: hasLink);
      if (link == null) return;
      await save(() => controller.add(url: link.url, name: link.name));
    }

    Future<void> changeLink(Wish wish) async {
      final link = await showWishLinkSheet(
        context,
        hasLink: hasLink,
        wish: wish,
      );
      if (link == null) return;
      if (link.url == wish.url && link.name == wish.name) return;
      await save(
        () => controller.change(wish.id, url: link.url, name: link.name),
      );
    }

    final Widget body;
    if (list == null) {
      body = Row(
        spacing: AppSpacing.space3,
        children: [
          Expanded(
            child: Text(
              strings.wishlistLoadFailedLine,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
          AppButton(
            label: strings.errorStateTryAgain,
            size: AppButtonSize.small,
            tone: AppButtonTone.secondary,
            onPressed: () => ref.invalidate(myWishlistProvider),
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          AppTileGrid(
            semanticLabel: strings.wishlistYoursHeading,
            tiles: [
              for (final wish in list)
                AppLinkTile(
                  key: ValueKey(wish.id),
                  link: wish.uri,
                  name: wish.name,
                  onTap: () => unawaited(changeLink(wish)),
                  onRemove: () =>
                      unawaited(save(() => controller.remove(wish.id))),
                ),
              if (max == null || list.length < max)
                AppAddTile(
                  label: strings.wishlistAddTile,
                  onTap: () => unawaited(addLink()),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Text(
              strings.wishlistYoursFootnote,
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Semantics(
              header: true,
              child: OneWordFits(
                strings.wishlistYoursHeading.toUpperCase(),
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }
}
