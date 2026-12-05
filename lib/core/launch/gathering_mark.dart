import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';
import '../theme/theme.dart';
import '../widgets/brand/circles_mark.dart';
import '../widgets/brand/mark_colors.dart';
import 'keyframes.dart';

/// The mark as it gathers at launch (Motions 1 and 2): the two circles
/// come in from apart, small and clear, and meet; then the lens pops
/// open past its size and settles.
///
/// [circles] is the meeting, already on its curve: 0 apart and unseen, 1
/// met (past 1 while it overshoots). [lens] is the lens's own plain
/// progress, 0 to 1. [breath] is the loader's, while Home isn't ready.
class GatheringMark extends StatelessWidget {
  const GatheringMark({
    super.key,
    required this.colors,
    required this.size,
    required this.circles,
    required this.lens,
    this.breath = 0,
  });

  final MarkColors colors;
  final double size;
  final double circles;
  final double lens;
  final double breath;

  /// The lens's size through its pop, as the boards draw it (`lPop`,
  /// `rPop`): from nothing past its size, then back.
  static double lensPop(double t) => keyframed(t, const [
    (at: 0, value: 0),
    (at: LaunchAmounts.lensPeakAt, value: LaunchAmounts.lensPeak),
    (at: 1, value: 1),
  ], AppEasing.easePop);

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: circles.clamp(0.0, 1.0),
      child: CirclesMark(
        colors: colors,
        size: size,
        breath: breath,
        spread: lerpDouble(LaunchAmounts.circlesApart, 0, circles)!,
        circleScale: lerpDouble(LaunchAmounts.circlesFrom, 1, circles)!,
        lensScale: lensPop(lens).clamp(0.0, double.infinity),
      ),
    );
  }
}
