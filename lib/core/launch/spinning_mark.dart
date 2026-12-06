import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';
import '../theme/theme.dart';
import '../widgets/brand/circles_mark.dart';
import '../widgets/brand/mark_colors.dart';
import 'keyframes.dart';

/// The launch mark (Motions 1, 25 and 26; Dec 5): two small circles,
/// apart, turn around the middle while the app loads, then grow and join
/// while they finish a last turn, and the lens pops in.
///
/// [appear] is the circles popping in from nothing, already on its curve
/// (past 1 while it overshoots). [turn] is how far the pair has turned, in
/// turns. [join] is the circles coming together, on its curve: 0 apart
/// and small, 1 joined. [lens] is the lens's own plain progress, 0 to 1.
class SpinningMark extends StatelessWidget {
  const SpinningMark({
    super.key,
    required this.colors,
    required this.size,
    this.appear = 1,
    this.turn = 0,
    this.join = 0,
    this.lens = 0,
  });

  /// The mark at rest: joined, the lens in.
  const SpinningMark.joined({
    super.key,
    required this.colors,
    required this.size,
  }) : appear = 1,
       turn = 0,
       join = 1,
       lens = 1;

  final MarkColors colors;
  final double size;
  final double appear;
  final double turn;
  final double join;
  final double lens;

  /// The lens's size through its pop, as the boards draw it (`kPop`,
  /// `lPop`): from nothing past its size, then back.
  static double lensPop(double t) => keyframed(t, const [
    (at: 0, value: 0),
    (at: LaunchAmounts.lensPeakAt, value: LaunchAmounts.lensPeak),
    (at: 1, value: 1),
  ], AppEasing.easePop);

  @override
  Widget build(BuildContext context) {
    final small = LaunchAmounts.spinScale * appear.clamp(0.0, double.infinity);
    return CirclesMark(
      colors: colors,
      size: size,
      turn: turn,
      spread: lerpDouble(LaunchAmounts.spinApart, 0, join)!,
      circleScale: lerpDouble(small, 1, join)!,
      lensScale: lensPop(lens).clamp(0.0, double.infinity),
    );
  }
}
