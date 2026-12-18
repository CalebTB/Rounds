import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../data/wishlist_repository.dart';
import 'wish_tile_end.dart';

/// A wish on a friend's wishlist, as a tile (V2BdayWish): `surface` with
/// the `outline` edge and `radius-md` corners, at least `date-tile-lg`
/// tall, `space-3` inside, as a wish list's link tile is (`AppLinkTile`).
/// At the top its name in `body-strong` (the site when it has none) over
/// the link icon and the site in `footnote` and `text-muted`, on one line;
/// at the bottom, `space-2` or more under them, its end for the reader
/// (`WishTileEnd`): Claim, Taken, "You're getting this" with Undo, or
/// "The group's chip-in" (bday-3).
///
/// The whole tile opens the link in the browser ([onOpen]); its end's
/// buttons are their own targets. A taken wish stays in its place (Decided
/// 5).
class FriendWishTile extends StatelessWidget {
  const FriendWishTile({
    super.key,
    required this.wish,
    required this.onOpen,
    required this.onClaim,
    required this.onUndo,
    required this.onOpenChipIn,
  });

  final PlanWish wish;
  final VoidCallback onOpen;
  final VoidCallback onClaim;
  final VoidCallback onUndo;
  final VoidCallback onOpenChipIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final site = wish.wish.site;
    final given = wish.wish.name?.trim() ?? '';
    final title = given.isEmpty ? site : given;
    final state = switch (wish.state) {
      WishState.open => null,
      WishState.taken => strings.wishlistTaken,
      WishState.yours => strings.wishlistYours,
      WishState.chipIn => strings.wishlistGroupChipIn,
    };
    return Pressable(
      onTap: onOpen,
      semanticLabel: [title, if (given.isNotEmpty) site, ?state].join(', '),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.dateTileLg),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.space2,
              children: [
                ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OneWordFits(
                        title,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      if (given.isNotEmpty) _SiteLine(site: site),
                    ],
                  ),
                ),
                WishTileEnd(
                  state: wish.state,
                  wishTitle: title,
                  onClaim: onClaim,
                  onUndo: onUndo,
                  onOpenChipIn: onOpenChipIn,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The link icon and the site, on one line, as `AppLinkTile` draws it.
class _SiteLine extends StatelessWidget {
  const _SiteLine({required this.site});

  final String site;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space1,
      children: [
        AppIcon(
          AppIcons.link,
          size: ComponentAmounts.tileSiteIcon,
          color: muted,
        ),
        Flexible(
          child: OneLineText(
            site,
            style: AppTextStyles.footnote.copyWith(color: muted),
          ),
        ),
      ],
    );
  }
}
