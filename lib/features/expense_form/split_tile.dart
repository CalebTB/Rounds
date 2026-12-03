import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'split_person.dart';

/// One person under "Split evenly between" (MvpExpenseNew, Motion 16): a
/// pill at least `tap-min` tall, their `avatar-xs` initial, their name in
/// `callout-strong` on one line, and a tick at the end while they are in.
///
/// In, it is `surface` with the 1px `outline` edge, the face in their
/// colour and the name in `text`. Tapped out it empties ("A person tapped
/// out empties, tick fades", Fade, `durationFast`): no ground, the 2px
/// `fill` ring, the face `fill` and everything in `text-subtle`, and the
/// tick fades out; tapped in again it fills the same way. The pill squeezes
/// as it is pressed (Motion 11) and gives a light haptic. With Reduce
/// Motion on nothing scales; the fill already fades.
///
/// A screen reader hears it as a checkbox, ticked while they are in.
class SplitTile extends StatelessWidget {
  const SplitTile({
    super.key,
    required this.person,
    required this.label,
    required this.picked,
    required this.onTap,
  });

  final SplitPerson person;

  /// What the tile says: their name, or "You" for the payer.
  final String label;
  final bool picked;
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
    return Pressable(
      onTap: tap == null
          ? null
          : () {
              unawaited(HapticFeedback.lightImpact());
              tap();
            },
      checked: picked,
      child: KeptTween<double>(
        tween: Tween(end: picked ? 1 : 0),
        duration: plan.duration,
        curve: plan.curve,
        builder: (context, t, _) {
          final ink = Color.lerp(c.textSubtle, c.text, t)!;
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: Color.lerp(c.surface.withValues(alpha: 0), c.surface, t),
              shape: StadiumBorder(
                side: BorderSide(
                  color: Color.lerp(c.fill, c.outline, t)!,
                  width: lerpDouble(
                    Hairlines.ring,
                    const BorderSide().width,
                    t,
                  )!,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.space2,
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space1,
                ),
                child: Row(
                  spacing: AppSpacing.space2,
                  children: [
                    _Face(person: person, t: t),
                    Expanded(
                      child: TileNameRoom(
                        room:
                            MediaQuery.textScalerOf(
                              context,
                            ).scale(AppTextStyles.calloutStrong.fontSize!) *
                            ComponentAmounts.personTileNameRoom,
                        child: OneLineText(
                          label,
                          style: AppTextStyles.calloutStrong.copyWith(
                            color: ink,
                          ),
                        ),
                      ),
                    ),
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: t.clamp(0.0, 1.0),
                        child: AppIcon(
                          AppIcons.check,
                          size: AppSizes.iconSm,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The person's initial on their colour, `avatar-xs`, in `caption-strong`;
/// `fill` and `text-subtle` while they are out, easing between the two
/// with the tile. The initial shrinks to fit the circle at the largest
/// text, as an avatar's does.
class _Face extends StatelessWidget {
  const _Face({required this.person, required this.t});

  final SplitPerson person;
  final double t;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarXs),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color.lerp(c.fill, person.color.ground(c), t),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                AppAvatar.initialOf(person.name),
                style: AvatarSize.xs.initialStyle.copyWith(
                  color: Color.lerp(c.textSubtle, person.color.ink(c), t),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
