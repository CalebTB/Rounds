import 'package:flutter/widgets.dart';

import 'reduce_motion.dart';

/// Flutter's `TweenAnimationBuilder`, keeping its length with the phone's
/// own Reduce Motion on (Sprint 2, decision 24, `ReduceMotion.behavior`).
///
/// It draws [builder] at [tween]'s end. When the end changes it eases
/// there from wherever it is, over [duration] on [curve]. The first build
/// starts at the end, unless [tween] has a beginning of its own.
///
/// The app's implicit animations (a fade, a scale, a colour, a ring) are
/// built on it, since Flutter's own can't be told to keep their length.
class KeptTween<T extends Object?> extends StatefulWidget {
  const KeptTween({
    super.key,
    required this.tween,
    required this.duration,
    required this.curve,
    required this.builder,
    this.child,
  });

  final Tween<T> tween;
  final Duration duration;
  final Curve curve;
  final ValueWidgetBuilder<T> builder;
  final Widget? child;

  @override
  State<KeptTween<T>> createState() => _KeptTweenState<T>();
}

class _KeptTweenState<T extends Object?> extends State<KeptTween<T>>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: widget.duration,
    animationBehavior: ReduceMotion.behavior,
  );
  late CurvedAnimation _eased = CurvedAnimation(
    parent: _run,
    curve: widget.curve,
  );
  late Tween<T> _tween = widget.tween;

  @override
  void initState() {
    super.initState();
    _tween.begin ??= _tween.end;
    if (_tween.begin != _tween.end) {
      _run.forward();
    } else {
      _run.value = 1;
    }
  }

  @override
  void didUpdateWidget(KeptTween<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.curve != oldWidget.curve) {
      _eased.dispose();
      _eased = CurvedAnimation(parent: _run, curve: widget.curve);
    }
    _run.duration = widget.duration;
    if (widget.tween.end == _tween.end) return;
    final now = _tween.evaluate(_eased);
    _tween = widget.tween
      ..begin = now
      ..end = widget.tween.end;
    _run.forward(from: 0);
  }

  @override
  void dispose() {
    _eased.dispose();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _eased,
    child: widget.child,
    builder: (context, child) =>
        widget.builder(context, _tween.evaluate(_eased), child),
  );
}
