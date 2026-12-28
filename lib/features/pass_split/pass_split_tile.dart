import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../split/share_swap.dart';

/// One person on the split screen (V2PlusSplit): their face, [name] over
/// their [share] ("$3.57"; "Paid · $3.57" for the buyer; "Not in"), on a
/// `surface` tile with the 1px `outline` edge.
///
/// Tapped, it squeezes (Motion 11) with a light haptic. Left out
/// ([inSplit] false) the tile falls back to `bg` with a `fill` edge, the
/// face fades and the name goes `text-muted`, in `durationFast`, while
/// every share swaps in place (Motion 70). With no [onTap], as the
/// buyer's, it can't be tapped.
///
/// A screen reader hears a checkbox, ticked while they are in.
class PassSplitTile extends StatelessWidget {
  const PassSplitTile({
    super.key,
    required this.personId,
    required this.name,
    required this.faceName,
    required this.share,
    required this.inSplit,
    required this.onTap,
  });

  final String personId;

  /// What the tile says: their name, or "You" for the buyer.
  final String name;

  /// Their own name, for the face's initial.
  final String faceName;
  final String share;
  final bool inSplit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tap = onTap;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final nameRoom =
        MediaQuery.textScalerOf(
          context,
        ).scale(AppTextStyles.bodyStrong.fontSize!) *
        ComponentAmounts.personTileNameRoom;
    return Semantics(
      label: '$name, $share',
      excludeSemantics: true,
      checked: tap == null ? null : inSplit,
      button: tap != null,
      onTap: tap,
      child: Pressable(
        onTap: tap == null
            ? null
            : () {
                unawaited(HapticFeedback.lightImpact());
                tap();
              },
        heard: false,
        child: KeptTween<double>(
          tween: Tween(end: inSplit ? 0 : 1),
          duration: plan.duration,
          curve: plan.curve,
          builder: (context, out, _) => DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(c.surface, c.bg, out),
              borderRadius: BorderRadius.circular(AppRadii.radiusMd),
              border: Border.all(color: Color.lerp(c.outline, c.fill, out)!),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                  vertical: AppSpacing.space2,
                ),
                child: Row(
                  spacing: AppSpacing.space3,
                  children: [
                    Opacity(
                      opacity: 1 - (1 - PassSplitAmounts.leftOutFace) * out,
                      child: AppAvatar(
                        name: faceName,
                        color: AvatarColor.forPerson(personId),
                        personId: personId,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TileNameRoom(
                            room: nameRoom,
                            child: OneLineText(
                              name,
                              style: AppTextStyles.bodyStrong.copyWith(
                                color: Color.lerp(c.text, c.textMuted, out),
                              ),
                            ),
                          ),
                          ShareSwap(
                            text: share,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
