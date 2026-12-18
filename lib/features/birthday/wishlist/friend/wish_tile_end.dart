import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../bring/widgets/bring_tile_motion.dart';
import '../data/wishlist_repository.dart';

/// The end of a wish's tile for the friend reading it (V2BdayWish): Claim
/// as the small `fill` button; "Taken" in `label` and `text-subtle`, with
/// no name on it; "You're getting this" in `label` with Undo, `space-2`
/// after it, in `label` and `text-muted`, Undo going under it once the two
/// don't fit side by side; or, on the plan's chip-in's gift (bday-3,
/// Builds 8), "The group's chip-in" in `label` and `text-muted`, which
/// opens the chip-in.
///
/// Motion 20 · Claim an item, as the bring list plays it: Claim squeezes
/// as it is pressed, and the old end sinks away as the new one rises into
/// its place (`BringLineFade`), the tile keeping its size and place. With
/// Reduce Motion on they only crossfade. Claim gives the success haptic
/// and Undo a light one. Every end is at least `tap-min` tall, so a tile
/// doesn't change height as its end changes.
class WishTileEnd extends StatelessWidget {
  const WishTileEnd({
    super.key,
    required this.state,
    required this.wishTitle,
    required this.onClaim,
    required this.onUndo,
    required this.onOpenChipIn,
  });

  final WishState state;

  /// The wish's name as its tile shows it, for what Undo says.
  final String wishTitle;
  final VoidCallback onClaim;
  final VoidCallback onUndo;

  /// Opens the plan's gift chip-in, from "The group's chip-in".
  final VoidCallback onOpenChipIn;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final Widget end = switch (state) {
      WishState.open => AppButton(
        label: strings.wishlistClaim,
        size: AppButtonSize.small,
        tone: AppButtonTone.secondary,
        onPressed: () {
          unawaited(HapticFeedback.successNotification());
          onClaim();
        },
      ),
      WishState.taken => ExcludeSemantics(
        child: Text(
          strings.wishlistTaken,
          style: AppTextStyles.label.copyWith(color: c.textSubtle),
        ),
      ),
      WishState.yours => Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.space2,
        children: [
          ExcludeSemantics(
            child: Text(
              strings.wishlistYours,
              style: AppTextStyles.label.copyWith(color: c.text),
            ),
          ),
          _TextButton(
            label: strings.wishlistUndo,
            semanticLabel: strings.wishlistUndoLabel(wishTitle),
            onTap: () {
              unawaited(HapticFeedback.lightImpact());
              onUndo();
            },
          ),
        ],
      ),
      WishState.chipIn => _TextButton(
        label: strings.wishlistGroupChipIn,
        semanticLabel: strings.wishlistGroupChipInLabel(wishTitle),
        onTap: onOpenChipIn,
      ),
    };
    // Each end takes the tile's width, its words at the start, so the old
    // and the new sit at the same place while they hand over.
    return BringLineFade(
      child: Align(
        key: ValueKey(state),
        alignment: AlignmentDirectional.centerStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: end,
          ),
        ),
      ),
    );
  }
}

/// Words in `label` and `text-muted` to tap, at least `tap-min` each way:
/// Undo, and "The group's chip-in".
class _TextButton extends StatelessWidget {
  const _TextButton({
    required this.label,
    required this.semanticLabel,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: semanticLabel,
    child: ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: AppSizes.tapMin,
        minHeight: AppSizes.tapMin,
      ),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: ExcludeSemantics(
          child: Text(
            label,
            style: AppTextStyles.label.copyWith(
              color: context.colors.textMuted,
            ),
          ),
        ),
      ),
    ),
  );
}
