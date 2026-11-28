import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'dim.dart';
import 'reduce_motion.dart';

/// Motion 10's other half: the screen underneath drifts left and dims
/// while the next one slides in over it, on `easeGlide`, and comes back on
/// Back ("Old screen drifts left, dims").
///
/// [animation] is the underneath screen's route's secondary animation: 0
/// while it is on top, 1 once it is covered. With [followsFinger] it
/// tracks a back swipe instead of running on its curve. With Reduce Motion
/// on the screen underneath stays still, and only the top one crossfades.
class PushUnder extends StatelessWidget {
  const PushUnder({
    super.key,
    required this.animation,
    required this.child,
    this.followsFinger = false,
  });

  final Animation<double> animation;
  final Widget child;
  final bool followsFinger;

  Animation<T> _along<T>(Animatable<T> tween) {
    if (followsFinger) return animation.drive(tween);
    return animation.drive(tween.chain(CurveTween(curve: AppEasing.easeGlide)));
  }

  @override
  Widget build(BuildContext context) {
    if (ReduceMotion.isOn(context)) return child;
    return SlideTransition(
      position: _along(
        Tween(
          begin: Offset.zero,
          end: const Offset(MotionAmounts.pushUnderShift, 0),
        ),
      ),
      textDirection: Directionality.of(context),
      child: DimTransition(
        brightness: _along(
          Tween<double>(begin: 1, end: MotionAmounts.pushUnderBrightness),
        ),
        child: child,
      ),
    );
  }
}
