import 'package:flutter/widgets.dart';

import 'reduce_motion.dart';

/// A route whose transition keeps its length with the phone's own Reduce
/// Motion on (Sprint 2, decision 24), as `ReduceMotion.behavior` says.
///
/// Flutter makes a route's controller itself, with the normal behavior,
/// so its Reduce Motion crossfade would be cut to a twentieth. Mix this
/// into every route the app pushes.
mixin KeepsMotionLength<T> on TransitionRoute<T> {
  @override
  AnimationController createAnimationController() => AnimationController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    debugLabel: debugLabel,
    vsync: navigator!,
    animationBehavior: ReduceMotion.behavior,
  );
}
