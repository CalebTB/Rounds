import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'arrival_cue.dart';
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
///
/// With a [cue], or under an `ArrivalCue`, it holds, unseen, until the
/// cue turns true, then plays: Motion 25's Home waits under the launch
/// cover until the overlap opens, and its blocks rise as the
/// `ArrivalCue` says.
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
    this.cue,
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

  /// What it waits on before it starts, when it waits.
  final ValueListenable<bool>? cue;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final Duration _wait =
      widget.after + AppDurations.durationStagger * widget.order;

  /// Motion 25's, when Home is under one.
  late final ArrivalCue? _arrival = ArrivalCue.of(context);

  late final double _distance = widget.rises && _arrival != null
      ? _arrival.distance
      : widget.distance;

  late final AnimationController _rise = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration:
        _wait +
        (widget.rises && _arrival != null ? _arrival.length : widget.length),
  );

  late final ValueListenable<bool>? _cue = widget.cue ?? _arrival?.cue;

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
    final cue = _cue;
    if (!widget.play || ReduceMotion.isOn(context)) {
      _rise.value = 1;
    } else if (cue == null || cue.value) {
      _rise.forward();
    } else {
      cue.addListener(_cued);
    }
  }

  void _cued() {
    if (!(_cue?.value ?? true)) return;
    _cue?.removeListener(_cued);
    if (mounted) _rise.forward();
  }

  @override
  void dispose() {
    if (_started) _cue?.removeListener(_cued);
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
            offset: Offset(0, widget.rises ? _distance * (1 - t) : 0),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
