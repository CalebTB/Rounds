import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_tween.dart';
import '../motion/pressable.dart';
import '../motion/reduce_motion.dart';
import 'choice_tick_label.dart';

/// One option of a choice (SegmentedControl README, Choice): its [label] in
/// [labelStyle], `callout-strong` unless given, [sidePadding] in from its
/// sides (`space-2` unless given), centred in a segment at least `choiceSegmentMin` tall,
/// `on-plum` once [picked] and `text` until then, the ink changing in
/// `durationFast` (Motion 5 · RSVP pick, `transition: color`). It presses
/// as everything tappable does (Motion 11 · Press feedback), and a screen
/// reader hears it as one of the choice's buttons, the picked one
/// "selected".
///
/// The plum under a picked option is the track's, which slides. With
/// [fills] the segment fades its own plum in and out instead, as it does
/// with Reduce Motion on, where nothing slides or pops.
///
/// With [ticks], a check comes before the words once it is picked, in
/// their ink (`ChoiceTickLabel`), as Secret Santa's "Are you in?" draws
/// it; the RSVP's choice has none.
///
/// A view switch (`AppViewSwitch`) gives its own inks: [pickedInk] and
/// [restingInk] for the words, [fill] for the ground it fades in, and its
/// own [minHeight].
class ChoiceSegment extends StatelessWidget {
  const ChoiceSegment({
    super.key,
    required this.label,
    required this.picked,
    required this.fills,
    required this.onTap,
    this.ticks = false,
    this.pickedInk,
    this.restingInk,
    this.fill,
    this.fillRadius = AppRadii.radiusSm,
    this.minHeight = ComponentAmounts.choiceSegmentMin,
    this.labelStyle = AppTextStyles.calloutStrong,
    this.sidePadding = AppSpacing.space2,
  });

  final String label;
  final bool picked;
  final bool fills;
  final VoidCallback onTap;
  final bool ticks;

  /// The words' ink picked and not: `on-plum` and `text` unless given.
  final Color? pickedInk;
  final Color? restingInk;

  /// The ground a segment that [fills] fades in: `plum` unless given.
  final Color? fill;
  final double fillRadius;
  final double minHeight;
  final TextStyle labelStyle;
  final double sidePadding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ground = fill ?? c.plum;
    // The board fades the ink and the fill on `ease`; the token is
    // easeSettle.
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final Widget face = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      // Room inside the plum's edges once the words outgrow the segment.
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: sidePadding,
          vertical: AppSpacing.space1,
        ),
        child: Center(
          child: KeptTween<Color?>(
            tween: ColorTween(
              end: picked ? pickedInk ?? c.onPlum : restingInk ?? c.text,
            ),
            duration: plan.duration,
            curve: plan.curve,
            builder: (context, ink, _) {
              final words = Text(
                label,
                textAlign: TextAlign.center,
                style: labelStyle.copyWith(color: ink),
              );
              if (!ticks) return words;
              return ChoiceTickLabel(label: words, picked: picked, color: ink);
            },
          ),
        ),
      ),
    );
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: fills
          ? KeptTween<Color?>(
              // Plum fading to nothing, not to black, on its way out.
              tween: ColorTween(
                end: picked ? ground : ground.withValues(alpha: 0),
              ),
              duration: plan.duration,
              curve: plan.curve,
              child: face,
              builder: (context, ground, face) => DecoratedBox(
                decoration: BoxDecoration(
                  color: ground,
                  borderRadius: BorderRadius.circular(fillRadius),
                ),
                child: face,
              ),
            )
          : face,
    );
  }
}
