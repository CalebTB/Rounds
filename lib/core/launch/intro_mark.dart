import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';
import '../theme/theme.dart';
import '../widgets/brand/mark_colors.dart';
import 'keyframes.dart';
import 'launch_schedule.dart';
import 'spinning_mark.dart';
import 'welcome_intro.dart';

/// Welcome's mark through Motion 1: the two small circles spin, then
/// grow and join on a last turn and the lens pops (`SpinningMark`), then
/// the whole mark squashes and springs back while two rings, first
/// `on-plum-muted` then coral, spread out from behind it and fade.
///
/// The mark only; the name under it never scales (`RisingLetters`).
class IntroMark extends StatelessWidget {
  const IntroMark({super.key, required this.intro, required this.size});

  final WelcomeIntro intro;

  /// The mark's box, as Welcome draws it at rest.
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _Ring(spread: intro.ringOne, color: c.onPlumMuted),
        _Ring(spread: intro.ringTwo, color: c.coral),
        AnimatedBuilder(
          animation: intro.motion,
          builder: (context, _) => Transform.scale(
            scale: keyframed(intro.squash.value, const [
              (at: 0, value: 1),
              (at: LaunchAmounts.squashLowAt, value: LaunchAmounts.squashLow),
              (at: LaunchAmounts.squashHighAt, value: LaunchAmounts.squashHigh),
              (at: 1, value: 1),
            ], WelcomeIntroSchedule.squash.curve),
            child: SpinningMark(
              colors: MarkColors.onPlum(c),
              size: size,
              appear: intro.appear.value,
              turn: intro.turn.value,
              join: intro.join.value,
              lens: intro.lens.value,
            ),
          ),
        ),
      ],
    );
  }
}

/// One ring: the mark's box as a circle outline, spreading from smaller
/// than the mark to well past it, brightest just after it starts.
class _Ring extends StatelessWidget {
  const _Ring({required this.spread, required this.color});

  final Animation<double> spread;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final curve = WelcomeIntroSchedule.ringOne.curve;
    return Positioned.fill(
      child: AnimatedBuilder(
        animation: spread,
        builder: (context, child) {
          final t = spread.value;
          return Opacity(
            opacity: keyframed(t, const [
              (at: 0, value: 0),
              (at: LaunchAmounts.ringPeakAt, value: LaunchAmounts.ringPeak),
              (at: 1, value: 0),
            ], curve),
            child: Transform.scale(
              scale: lerpDouble(
                LaunchAmounts.ringFrom,
                LaunchAmounts.ringTo,
                curve.transform(t),
              ),
              child: child,
            ),
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: Hairlines.ring),
          ),
        ),
      ),
    );
  }
}
