import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The bell's part of Motion 9 · Tabs + the bell, when a push arrives:
///
/// - the bell rings once, swinging from near its top to each of the
///   board's angles and back to rest, on Glide in `durationSlow` (the
///   board's 700 ms);
/// - the coral dot pops on, from nothing past full size and back, on Pop
///   in `durationFast`, after `durationFast` (the board draws 300 ms after
///   150 ms; the nearest token for both is `durationFast`).
///
/// Each step between the board's keyframes runs on the token's curve, as
/// the board's keyframes do. With Reduce Motion on nothing turns or
/// scales: the bell stays still and the dot fades in over `durationFast`.
///
/// At rest both stand at their end: a dot shown when Home opens is simply
/// there, with no pop.
class BellMotion {
  BellMotion({required TickerProvider vsync})
    : _ring = AnimationController(
        vsync: vsync,
        duration: AppDurations.durationSlow,
        animationBehavior: ReduceMotion.behavior,
        value: 1,
      ),
      _dot = AnimationController(
        vsync: vsync,
        duration: AppDurations.durationFast * 2,
        animationBehavior: ReduceMotion.behavior,
        value: 1,
      );

  final AnimationController _ring;
  final AnimationController _dot;
  bool _still = false;

  /// The bell's angle, in radians, through the ring.
  late final Animation<double> _angle = _swing().animate(_ring);

  /// The share of the dot's run that is its wait: `durationFast` of
  /// `durationFast * 2`.
  static const _popAfter = 0.5;

  /// The dot's size through its pop: still for the wait, then the pop.
  late final Animation<double> _pop = _popping().animate(
    CurvedAnimation(parent: _dot, curve: const Interval(_popAfter, 1)),
  );

  /// Rings the bell and pops the dot on, or, [still], fades the dot in.
  /// With [dotShowing] the dot is already on and stays as it is: the board
  /// pops it only as it appears (`.n-dot` plays when `unread` turns on).
  /// With [swing] off the bell stays at rest and only the dot comes: a
  /// chat message ("Chat messages just get the dot", MotionNav).
  void ring({required bool still, bool dotShowing = false, bool swing = true}) {
    _still = still;
    if (still) {
      _ring.value = 1;
      _dot.duration = AppDurations.durationFast;
    } else {
      _dot.duration = AppDurations.durationFast * 2;
      // A chat message's dot leaves the bell as it is: at rest, or
      // finishing a ring already under way.
      if (swing) _ring.forward(from: 0);
    }
    if (!dotShowing) _dot.forward(from: 0);
  }

  /// Wraps the bell's icon in its ring.
  Widget ringing(Widget icon) => AnimatedBuilder(
    animation: _ring,
    child: icon,
    builder: (context, child) => Transform.rotate(
      angle: _angle.value,
      alignment: Alignment(0, MotionAmounts.bellRingPivot * 2 - 1),
      child: child,
    ),
  );

  /// Wraps the dot in its pop, or its fade with Reduce Motion on.
  Widget popping(Widget dot) => AnimatedBuilder(
    animation: _dot,
    child: dot,
    builder: (context, child) => _still
        ? Opacity(
            opacity: AppEasing.easeSettle.transform(_dot.value),
            child: child,
          )
        : Transform.scale(scale: _pop.value, child: child),
  );

  void dispose() {
    _ring.dispose();
    _dot.dispose();
  }

  /// Rest, each of the board's angles in turn, then rest, each step on
  /// Glide, weighted by where the board puts it.
  static TweenSequence<double> _swing() {
    const degrees = MotionAmounts.bellRingDegrees;
    const stops = MotionAmounts.bellRingStops;
    final angles = [0.0, ...degrees.map(_radians), 0.0];
    final at = [0.0, ...stops, 1.0];
    return TweenSequence([
      for (var i = 0; i < angles.length - 1; i++)
        TweenSequenceItem(
          tween: Tween(
            begin: angles[i],
            end: angles[i + 1],
          ).chain(CurveTween(curve: AppEasing.easeGlide)),
          weight: at[i + 1] - at[i],
        ),
    ]);
  }

  /// From nothing to the peak, then back to full size, each on Pop.
  static TweenSequence<double> _popping() => TweenSequence([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 0,
        end: MotionAmounts.bellDotPopPeak,
      ).chain(CurveTween(curve: AppEasing.easePop)),
      weight: MotionAmounts.bellDotPopPeakAt,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: MotionAmounts.bellDotPopPeak,
        end: 1,
      ).chain(CurveTween(curve: AppEasing.easePop)),
      weight: 1 - MotionAmounts.bellDotPopPeakAt,
    ),
  ]);

  static double _radians(double degrees) => degrees * math.pi / 180;
}
