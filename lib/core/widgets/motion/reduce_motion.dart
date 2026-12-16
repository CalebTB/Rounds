import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';

/// How a motion runs: as drawn, or as the fast crossfade.
@immutable
class MotionPlan {
  const MotionPlan({required this.duration, required this.curve})
    : crossfade = false;

  const MotionPlan._crossfade()
    : duration = AppDurations.durationFast,
      curve = AppEasing.easeSettle,
      crossfade = true;

  /// What every motion becomes with Reduce Motion on: nothing moves or
  /// scales, it fades over `durationFast`.
  static const MotionPlan fade = MotionPlan._crossfade();

  final Duration duration;
  final Curve curve;

  /// True when the motion must not move or scale anything, only fade.
  final bool crossfade;

  /// True when the motion may move and scale as drawn.
  bool get moves => !crossfade;
}

/// The one place that asks whether the phone has Reduce Motion on.
///
/// Every motion in Rounds reads it here, so turning the setting on swaps
/// each one for the fast crossfade (design/motion/MotionSystem.dc.html,
/// "Reduce Motion").
abstract final class ReduceMotion {
  /// Whether the phone asks for less motion: the iPhone's Reduce Motion,
  /// or Android's Remove animations. Flutter reports the two as separate
  /// flags, and the iPhone's sets only `reduceMotion`.
  static bool isOn(BuildContext context) =>
      MediaQuery.reduceMotionOf(context) ||
      MediaQuery.disableAnimationsOf(context);

  /// How every animation the app runs behaves with the phone's own Reduce
  /// Motion on: at its full length (Sprint 2, decision 24).
  ///
  /// Flutter cuts an `AnimationController` of the normal behavior to a
  /// twentieth of its length when the phone asks for less motion, so the
  /// fast crossfade would last about 10 ms, too quick to see. The app
  /// already swaps every motion for that crossfade (`plan`), so its
  /// controllers keep their length: give each this behavior, and use
  /// `KeptTween`, `KeptSwitcher` and `KeepsMotionLength` in place of
  /// Flutter's own implicit animations and routes, whose controllers can't
  /// be told.
  static const AnimationBehavior behavior = AnimationBehavior.preserve;

  /// The plan for a motion drawn with [duration] on [curve]: that, or the
  /// fast crossfade when Reduce Motion is on.
  static MotionPlan plan(
    BuildContext context, {
    required Duration duration,
    required Curve curve,
  }) {
    if (isOn(context)) return MotionPlan.fade;
    return MotionPlan(duration: duration, curve: curve);
  }
}
