import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'reduce_motion.dart';

/// Words that tick when what they say changes, as the counts under Who's
/// coming do when you answer (Motion 5 · RSVP pick, "You join Who's
/// coming, counts tick"; the board's `mTickA` and `mTickB`): the old words
/// go at once and the new ones rise into place from `space-1` below and
/// from clear, on `easeSettle` in `durationFast`.
///
/// [value] is what the words say, such as the counts; [child] shows it.
/// Nothing moves when it is first built, or when [child] is rebuilt with
/// the same [value].
///
/// With Reduce Motion on nothing moves: the old words crossfade to the new
/// ones in `durationFast`, the fast crossfade. Text never changes size; it
/// moves and fades whole.
class TickIn extends StatefulWidget {
  const TickIn({super.key, required this.value, required this.child});

  final Object? value;
  final Widget child;

  @override
  State<TickIn> createState() => _TickInState();
}

class _TickInState extends State<TickIn> with SingleTickerProviderStateMixin {
  late final AnimationController _tick = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  );

  /// The words before the change, kept for the crossfade.
  Widget? _was;
  bool _fades = false;

  @override
  void didUpdateWidget(TickIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    _fades = ReduceMotion.isOn(context);
    _was = _fades ? oldWidget.child : null;
    _tick.forward(from: 0);
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tick,
      child: widget.child,
      builder: (context, child) {
        final run = _tick.value;
        final t = (_fades ? MotionPlan.fade.curve : AppEasing.easeSettle)
            .transform(run);
        final was = _was;
        if (_fades) {
          if (run >= 1 || was == null) return child!;
          return Stack(
            alignment: AlignmentDirectional.topStart,
            children: [
              // Only the new words are read while the old ones fade.
              ExcludeSemantics(
                child: Opacity(opacity: 1 - t, child: was),
              ),
              Opacity(opacity: t, child: child),
            ],
          );
        }
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, AppSpacing.space1 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}
