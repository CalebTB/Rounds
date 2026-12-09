import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import 'kept_tween.dart';
import 'reduce_motion.dart';

/// Opens [child] under what is above it, and folds it away again, as
/// Repeats' Custom controls open under the tiles (Motion 19, "Custom opens
/// its controls below"): its height grows from nothing on `easeSettle` in
/// `durationBase`, pushing what is under it down, while it fades in over
/// `durationFast`. Folding runs the same way back.
///
/// [openAfter] and [foldAfter] hold an opening or a folding back that
/// long first, a duration token, as the Secret Santa question opens
/// `durationFast` after Going fills and the Secret Santa card folds in
/// the same beat (Motion 35 · Santa ask; Motions 36 and 37 bring the
/// card back `durationFast` after the question folds). Each is read when
/// [open] changes; a change back before it plays calls it off. Both are
/// none unless given.
///
/// [heightCurve] is the curve the height moves on: `easeSettle` unless
/// given, as Motion 19 draws it; the Secret Santa question and the card it
/// folds glide (`easeGlide`, Motions 35 to 37). The fade keeps
/// `easeSettle`.
///
/// With Reduce Motion on nothing grows and nothing waits: it takes its
/// room at once and fades in over `durationFast`, the fast crossfade, and
/// folds the same way back. Text never changes size; it is clipped, never
/// scaled.
///
/// Folded, [child] isn't built, so a screen reader and focus skip it.
class Unfold extends StatefulWidget {
  const Unfold({
    super.key,
    required this.open,
    required this.child,
    this.openAfter = Duration.zero,
    this.foldAfter = Duration.zero,
    this.heightCurve = AppEasing.easeSettle,
  });

  final bool open;
  final Widget child;
  final Duration openAfter;
  final Duration foldAfter;
  final Curve heightCurve;

  @override
  State<Unfold> createState() => _UnfoldState();
}

class _UnfoldState extends State<Unfold> {
  /// Whether it shows open now: [Unfold.open], once its wait is over.
  late bool _open = widget.open;
  Timer? _wait;

  @override
  void didUpdateWidget(Unfold oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    _wait?.cancel();
    _wait = null;
    final after = widget.open ? widget.openAfter : widget.foldAfter;
    if (after == Duration.zero || ReduceMotion.isOn(context)) {
      _open = widget.open;
      return;
    }
    _wait = Timer(after, () {
      if (mounted) setState(() => _open = widget.open);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = _open;
    final still = ReduceMotion.isOn(context);
    final shown = open ? 1.0 : 0.0;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptTween<double>(
      tween: Tween(end: shown),
      duration: fade.duration,
      curve: fade.curve,
      builder: (context, opacity, _) => KeptTween<double>(
        tween: Tween(end: shown),
        duration: AppDurations.durationBase,
        curve: widget.heightCurve,
        builder: (context, height, _) {
          // With Reduce Motion on the room follows the fade: there at once
          // to open, gone once it has faded out.
          final room = still ? (open || opacity > 0 ? 1.0 : 0.0) : height;
          if (room <= 0 && opacity <= 0) return const SizedBox.shrink();
          return ExcludeSemantics(
            excluding: !open,
            child: ClipRect(
              child: Align(
                alignment: AlignmentDirectional.topStart,
                heightFactor: room.clamp(0.0, 1.0),
                child: Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: widget.child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
