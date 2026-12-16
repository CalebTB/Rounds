import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'share_swap.dart';

/// One person under "Who came" on Split the cost (V2CostSplit): a
/// `surface` tile with the 1px `outline` edge and `radius-md` corners, at
/// least `row-min` tall, `space-2` by `space-3` inside: their `avatar-sm`
/// face, `space-3` from their [name] in `body-strong` on one line, ending
/// in "…", over their [share] in `footnote` and `text-muted` ("$15.00";
/// "Paid · $15.00" for the host; "Left out").
///
/// Tapped, it squeezes as every tappable thing does (Motion 11) with a
/// light haptic. Left out ([inSplit] false) it dims to
/// `SplitAmounts.leftOutOpacity` in `durationFast` (MotionSplit's `xDim`),
/// and its words swap as every share's do (`ShareSwap`, [order] in the
/// grid). With no [onTap], as the host's, it can't be tapped.
///
/// A screen reader hears it as a checkbox, ticked while they are in, with
/// their name and share.
class SplitShareTile extends StatelessWidget {
  const SplitShareTile({
    super.key,
    required this.personId,
    required this.name,
    required this.faceName,
    required this.share,
    required this.inSplit,
    required this.order,
    required this.onTap,
  });

  final String personId;

  /// What the tile says: their name, or "You" for the host.
  final String name;

  /// Their own name, for the face's initial.
  final String faceName;
  final String share;
  final bool inSplit;
  final int order;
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
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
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
              AppAvatar(
                name: faceName,
                color: AvatarColor.forPerson(personId),
                personId: personId,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TileNameRoom(
                      room:
                          MediaQuery.textScalerOf(
                            context,
                          ).scale(AppTextStyles.bodyStrong.fontSize!) *
                          ComponentAmounts.personTileNameRoom,
                      child: OneLineText(
                        name,
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: c.text,
                        ),
                      ),
                    ),
                    ShareSwap(
                      text: share,
                      order: order,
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
    );
    return Semantics(
      label: share.isEmpty ? name : '$name, $share',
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
        child: AnimatedOpacity(
          opacity: inSplit ? 1 : SplitAmounts.leftOutOpacity,
          duration: plan.duration,
          curve: plan.curve,
          child: tile,
        ),
      ),
    );
  }
}
