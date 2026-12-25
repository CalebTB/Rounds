import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Motion 34's crossfade (`xOut` then `xIn`): after [delay], what was there
/// fades out in `durationFast`, then [child] fades in in `durationFast`.
/// Nothing moves and no words change size; the room it takes follows the
/// one showing, over the same time.
///
/// With Reduce Motion on it is the fast crossfade, the two at once, with
/// no delay.
class SignCrossfade extends StatelessWidget {
  const SignCrossfade({
    super.key,
    required this.child,
    this.delay = Duration.zero,
  });

  /// A widget with its own key for each state, so a change of state is a
  /// change of child.
  final Widget child;

  /// How long after the change it starts: the count waits for the field
  /// (Motion 34, "Count updates").
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    const fast = AppDurations.durationFast;
    final total = still ? fast : delay + fast * 2;
    final outEnds = still
        ? 1.0
        : (delay + fast).inMicroseconds / total.inMicroseconds;
    final outStarts = still ? 0.0 : delay.inMicroseconds / total.inMicroseconds;
    // A child going out runs its animation backwards, from 1 to 0, so its
    // part of the run is turned round.
    final out = Interval(
      1 - outEnds,
      1 - outStarts,
      curve: AppEasing.easeSettle,
    );
    final into = Interval(still ? 0 : outEnds, 1, curve: AppEasing.easeSettle);
    return AnimatedSize(
      duration: total,
      curve: AppEasing.easeSettle,
      alignment: AlignmentDirectional.topStart,
      child: KeptSwitcher(
        duration: total,
        switchInCurve: into,
        switchOutCurve: out,
        // Both laid out as they are, so the one going out keeps its own
        // size while it fades.
        layoutBuilder: (current, previous) => Stack(
          alignment: AlignmentDirectional.topStart,
          fit: StackFit.passthrough,
          children: [...previous, ?current],
        ),
        child: child,
      ),
    );
  }
}
