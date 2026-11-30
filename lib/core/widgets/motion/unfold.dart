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
/// With Reduce Motion on nothing grows: it takes its room at once and
/// fades in over `durationFast`, the fast crossfade, and folds the same
/// way back. Text never changes size; it is clipped, never scaled.
///
/// Folded, [child] isn't built, so a screen reader and focus skip it.
class Unfold extends StatelessWidget {
  const Unfold({super.key, required this.open, required this.child});

  final bool open;
  final Widget child;

  @override
  Widget build(BuildContext context) {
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
        curve: AppEasing.easeSettle,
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
                child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
              ),
            ),
          );
        },
      ),
    );
  }
}
