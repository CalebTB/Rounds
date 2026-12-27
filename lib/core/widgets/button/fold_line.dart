import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';

/// The line under a list that shows only its first few (V2PollCardTwelve,
/// V2WishMany): "and 6 more choices" or "Show all 22 links" with a
/// chevron pointing down, and once the rest is open "Show fewer" with it
/// pointing up. `callout-strong` in `text`, centred, at least `tap-min`
/// tall, `space-1` between the words and the chevron.
///
/// The chevron turns over as the rest unfolds, on `easeSettle` in
/// `durationBase` (Motion 75). With Reduce Motion on it is simply the
/// other way up.
class FoldLine extends StatelessWidget {
  const FoldLine({
    super.key,
    required this.label,
    required this.open,
    required this.onTap,
  });

  /// What it says now: how many more there are, or "Show fewer".
  final String label;

  /// Whether the rest shows.
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.space1,
          children: [
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: AppTextStyles.calloutStrong.copyWith(color: c.text),
              ),
            ),
            KeptTween<double>(
              tween: Tween(end: open ? 1 : 0),
              duration: plan.moves ? plan.duration : Duration.zero,
              curve: plan.curve,
              builder: (context, turned, child) =>
                  Transform.rotate(angle: math.pi * turned, child: child),
              child: AppIcon(
                AppIcons.chevronDown,
                color: c.text,
                size: LiveCardAmounts.openChevron,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
