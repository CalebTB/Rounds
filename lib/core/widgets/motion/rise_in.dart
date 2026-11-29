import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'reduce_motion.dart';

/// A block rising into place as a screen lands: up [distance] (`space-2`)
/// from below and in from clear, on `easeSettle` in [length]
/// (`durationFast`), starting [order] `durationStagger`s after [after]
/// (Motion 23 · Home rises in, block by block; Loading README, "rows rise
/// in on ease-settle with a duration-stagger delay between them"). Motion 8's
/// wish list items rise farther and slower: `space-3` over `durationBase`.
///
/// With [rises] false it only fades in, as Motion 23's top bar does. With
/// Reduce Motion on, or [play] false, it is in place from the start: the
/// screen comes in as one piece. Text never changes size; it moves whole.
class RiseIn extends StatefulWidget {
  const RiseIn({
    super.key,
    required this.child,
    this.order = 0,
    this.after = Duration.zero,
    this.rises = true,
    this.play = true,
    this.distance = AppSpacing.space2,
    this.length = AppDurations.durationFast,
  });

  final Widget child;

  /// Its place among the blocks rising together, from 0.
  final int order;

  /// How long every block waits first: Motion 23 waits `durationFast` for
  /// the last setup step to fade.
  final Duration after;

  /// False to fade in without moving.
  final bool rises;

  /// False to show it in place at once.
  final bool play;

  /// How far below its place it starts, a space token.
  final double distance;

  /// How long the rise itself takes, after the wait, a duration token.
  final Duration length;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final Duration _wait =
      widget.after + AppDurations.durationStagger * widget.order;

  late final AnimationController _rise = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: _wait + widget.length,
  );

  late final Animation<double> _in = _rise.drive(
    CurveTween(
      curve: Interval(
        _wait.inMicroseconds / _rise.duration!.inMicroseconds,
        1,
        curve: AppEasing.easeSettle,
      ),
    ),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.play && !ReduceMotion.isOn(context)) {
      _rise.forward();
    } else {
      _rise.value = 1;
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _in,
      builder: (context, child) {
        final t = _in.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, widget.rises ? widget.distance * (1 - t) : 0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
