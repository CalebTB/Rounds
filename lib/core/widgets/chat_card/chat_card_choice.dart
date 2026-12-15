import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../avatar/app_avatar_stack.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/kept_switcher.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';
import 'chat_card_faces.dart';

/// One answer or choice on a live card in a chat (V2HeadcountCard's In,
/// Maybe and Out; from Part E a poll's choices): at least `tap-min` tall,
/// `radius-md`, `fill` with its [label] in `body-strong`, a bar behind it
/// for its [share] of the group, then its [faces] and its [count] in
/// `label`. The reader's own pick ([picked]) is `plum` with `on-plum`, a
/// tick before its label, and its bar in `on-plum-muted`.
///
/// Motion 42 · The headcount fills, and Motion 5's pick: the row fills
/// plum, or back, with a fade in `durationFast`; the bar grows to its share
/// on `easeSettle` in `durationBase`; a new face drops in
/// (`ChatCardFaces`); the count crossfades in `durationFast`, its text
/// never changing size. With Reduce Motion on the bar and the faces
/// crossfade too.
///
/// [onTap] null leaves it untappable, as on a closed card; with [enabled]
/// false, offline, it is dimmed too.
class ChatCardChoice extends StatelessWidget {
  const ChatCardChoice({
    super.key,
    required this.label,
    required this.count,
    required this.share,
    required this.faces,
    required this.picked,
    required this.onTap,
    required this.semanticLabel,
    this.enabled = true,
  });

  final String label;
  final int count;

  /// From 0 to 1: how much of the row its bar fills.
  final double share;
  final List<AvatarPerson> faces;
  final bool picked;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final still = fade.crossfade;
    final row = KeptTween<double>(
      tween: Tween(end: picked ? 1 : 0),
      duration: fade.duration,
      curve: fade.curve,
      builder: (context, filled, _) {
        final ink = Color.lerp(c.text, c.onPlum, filled)!;
        final barInk = Color.lerp(c.lavender, c.onPlumMuted, filled)!;
        return ClipRRect(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusMd),
          ),
          child: ColoredBox(
            color: Color.lerp(c.fill, c.plum, filled)!,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _Bar(
                    share: share,
                    color: barInk.withValues(
                      alpha: barInk.a * ChatCardAmounts.barOpacity,
                    ),
                    still: still,
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space3,
                    ),
                    child: Row(
                      spacing: AppSpacing.space2,
                      children: [
                        if (filled > 1 / 2)
                          AppIcon(
                            AppIcons.check,
                            color: ink,
                            size: ChatCardAmounts.answerTick,
                          ),
                        Expanded(
                          child: Text(
                            label,
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: ink,
                            ),
                          ),
                        ),
                        ChatCardFaces(people: faces, ring: c.surface),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: ChatCardAmounts.countMinWidth,
                          ),
                          child: KeptSwitcher(
                            duration: AppDurations.durationFast,
                            switchInCurve: AppEasing.easeSettle,
                            switchOutCurve: AppEasing.easeSettle,
                            layoutBuilder: _endAligned,
                            child: Text(
                              '$count',
                              key: ValueKey(count),
                              textAlign: TextAlign.end,
                              style: AppTextStyles.label.copyWith(color: ink),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return Opacity(
      opacity: enabled ? 1 : ComponentAmounts.subtleDisabledOpacity,
      child: Pressable(
        onTap: enabled ? onTap : null,
        semanticLabel: semanticLabel,
        selected: picked,
        child: ExcludeSemantics(child: row),
      ),
    );
  }

  static Widget _endAligned(Widget? current, List<Widget> previous) => Stack(
    alignment: AlignmentDirectional.centerEnd,
    children: [...previous, ?current],
  );
}

/// The share behind a row: it grows on `easeSettle` in `durationBase`, or
/// with Reduce Motion on crossfades to its new width.
class _Bar extends StatelessWidget {
  const _Bar({required this.share, required this.color, required this.still});

  final double share;
  final Color color;
  final bool still;

  @override
  Widget build(BuildContext context) {
    Widget bar(double width) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: width.clamp(0.0, 1.0),
      heightFactor: 1,
      child: ColoredBox(color: color),
    );
    if (still) {
      return KeptSwitcher(
        duration: AppDurations.durationFast,
        switchInCurve: AppEasing.easeSettle,
        switchOutCurve: AppEasing.easeSettle,
        layoutBuilder: (current, previous) =>
            Stack(fit: StackFit.expand, children: [...previous, ?current]),
        child: KeyedSubtree(key: ValueKey(share), child: bar(share)),
      );
    }
    return KeptTween<double>(
      tween: Tween(end: share),
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
      builder: (context, width, _) => bar(width),
    );
  }
}
