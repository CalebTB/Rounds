import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A share's words as the split changes (Motion 31 · Splitting the cost):
/// an amount never counts up, grows or shrinks; it is swapped. The old
/// words fade out in `durationFast`, then the new ones fade in in
/// `durationFast` (MotionSplit's `xOut` then `xIn`). Words arriving where
/// there were none, as each share once the total is typed, rise into place
/// from `space-3` below in `durationBase` on `easeSettle` (`xUp`). Each
/// tile waits its [order] in `durationStagger`s first, so the change runs
/// across the grid.
///
/// With Reduce Motion on the old words crossfade to the new in one
/// `durationFast`, with no wait and no rise.
///
/// The words are left out of the semantics tree: the tile says them.
class ShareSwap extends StatefulWidget {
  const ShareSwap({
    super.key,
    required this.text,
    required this.style,
    this.order = 0,
  });

  /// What it says; empty while there is nothing to say, keeping its line.
  final String text;
  final TextStyle style;
  final int order;

  @override
  State<ShareSwap> createState() => _ShareSwapState();
}

class _ShareSwapState extends State<ShareSwap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
  )..value = 1;
  late String _from = widget.text;
  late String _to = widget.text;
  _Swap _swap = const _Swap.still();

  @override
  void didUpdateWidget(ShareSwap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text == _to) return;
    // A change mid-swap starts from what shows most.
    _from = _run.value < 1 && _swap.fromShows(_run.value) ? _from : _to;
    _to = widget.text;
    _swap = ReduceMotion.isOn(context)
        ? const _Swap.crossfade()
        : _Swap.of(from: _from, order: widget.order);
    _run
      ..duration = _swap.length
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _run,
      builder: (context, _) {
        final t = _run.value;
        final going = _swap.going(t);
        final coming = _swap.coming(t);
        return Stack(
          children: [
            // Keeps one line of room when neither says anything.
            Opacity(opacity: 0, child: Text('', style: widget.style)),
            if (going > 0 && _from.isNotEmpty)
              Opacity(
                opacity: going,
                child: Text(_from, style: widget.style),
              ),
            if (coming > 0)
              Transform.translate(
                offset: Offset(0, _swap.below(t)),
                child: Opacity(
                  opacity: coming,
                  child: Text(_to, style: widget.style),
                ),
              ),
          ],
        );
      },
    ),
  );
}

/// When the old words go and the new ones come, along one run of
/// [length].
@immutable
class _Swap {
  const _Swap({
    required this.length,
    required this.outStart,
    required this.inStart,
    required this.inLength,
    required this.rises,
  });

  /// At rest: the new words show.
  const _Swap.still()
    : length = Duration.zero,
      outStart = Duration.zero,
      inStart = Duration.zero,
      inLength = Duration.zero,
      rises = false;

  /// The fast crossfade, for Reduce Motion.
  const _Swap.crossfade()
    : length = AppDurations.durationFast,
      outStart = Duration.zero,
      inStart = Duration.zero,
      inLength = AppDurations.durationFast,
      rises = false;

  /// Motion 31's swap from [from], after [order] staggers.
  factory _Swap.of({required String from, required int order}) {
    final wait = AppDurations.durationStagger * order;
    final rises = from.isEmpty;
    final inStart = rises ? wait : wait + AppDurations.durationFast;
    final inLength = rises
        ? AppDurations.durationBase
        : AppDurations.durationFast;
    return _Swap(
      length: inStart + inLength,
      outStart: wait,
      inStart: inStart,
      inLength: inLength,
      rises: rises,
    );
  }

  final Duration length;
  final Duration outStart;
  final Duration inStart;
  final Duration inLength;
  final bool rises;

  double _part(double t, Duration start, Duration span) {
    if (length == Duration.zero || span == Duration.zero) return 1;
    final at = length * t - start;
    return (at.inMicroseconds / span.inMicroseconds).clamp(0.0, 1.0);
  }

  /// How much of the old words show at [t].
  double going(double t) =>
      1 -
      AppEasing.easeSettle.transform(
        _part(t, outStart, AppDurations.durationFast),
      );

  /// How much of the new words show at [t].
  double coming(double t) =>
      AppEasing.easeSettle.transform(_part(t, inStart, inLength));

  /// How far below its place the new words are at [t].
  double below(double t) => rises ? AppSpacing.space3 * (1 - coming(t)) : 0;

  /// Whether the old words still show more than the new at [t].
  bool fromShows(double t) => going(t) > coming(t);
}
