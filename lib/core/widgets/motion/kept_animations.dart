import 'package:flutter/widgets.dart';

import 'kept_tween.dart';

/// Flutter's `AnimatedOpacity`, keeping its length with the phone's own
/// Reduce Motion on (Sprint 2, decision 24): [child] eases to [opacity].
class KeptOpacity extends StatelessWidget {
  const KeptOpacity({
    super.key,
    required this.opacity,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final double opacity;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(end: opacity),
    duration: duration,
    curve: curve,
    child: child,
    builder: (context, value, child) => Opacity(opacity: value, child: child),
  );
}

/// Flutter's `AnimatedScale`, keeping its length with the phone's own
/// Reduce Motion on (Sprint 2, decision 24): [child] eases to [scale].
class KeptScale extends StatelessWidget {
  const KeptScale({
    super.key,
    required this.scale,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final double scale;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(end: scale),
    duration: duration,
    curve: curve,
    child: child,
    builder: (context, value, child) =>
        Transform.scale(scale: value, child: child),
  );
}

/// Flutter's `AnimatedSlide`, keeping its length with the phone's own
/// Reduce Motion on (Sprint 2, decision 24): [child] eases to [offset], a
/// share of its own size.
class KeptSlide extends StatelessWidget {
  const KeptSlide({
    super.key,
    required this.offset,
    required this.duration,
    required this.curve,
    required this.child,
  });

  final Offset offset;
  final Duration duration;
  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<Offset>(
    tween: Tween(end: offset),
    duration: duration,
    curve: curve,
    child: child,
    builder: (context, value, child) =>
        FractionalTranslation(translation: value, child: child),
  );
}
