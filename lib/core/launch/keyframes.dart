import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';

/// One stop of a keyframed value: [value] at [at], a share of the part.
typedef Keyframe = ({double at, double value});

/// A value through [stops], with [curve] on each step between two stops,
/// as a CSS keyframe animation runs its timing function: [t] is the
/// part's plain progress, 0 to 1. The first stop is at 0 and the last at
/// 1.
double keyframed(double t, List<Keyframe> stops, Curve curve) {
  for (var i = 1; i < stops.length; i++) {
    final from = stops[i - 1];
    final to = stops[i];
    if (t <= to.at || i == stops.length - 1) {
      final span = to.at - from.at;
      final local = span <= 0 ? 1.0 : ((t - from.at) / span).clamp(0.0, 1.0);
      return lerpDouble(from.value, to.value, curve.transform(local))!;
    }
  }
  return stops.last.value;
}
