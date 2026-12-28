import 'package:material_ui/material_ui.dart';

import '../../../core/theme/photo_ask_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// "Each photo pops into its spot" (Motion 57): on Pop in `duration-fast`,
/// one after another a `duration-stagger` apart by [turn]. A null [turn]
/// was there already and just shows. With Reduce Motion on it fades in.
///
/// It plays once, as it is first built: give each photo's its own key.
class PhotoPopsIn extends StatefulWidget {
  const PhotoPopsIn({super.key, required this.turn, required this.child});

  final int? turn;
  final Widget child;

  @override
  State<PhotoPopsIn> createState() => _PhotoPopsInState();
}

class _PhotoPopsInState extends State<PhotoPopsIn>
    with SingleTickerProviderStateMixin {
  late final Duration _wait = AppDurations.durationStagger * (widget.turn ?? 0);
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: _wait + AppDurations.durationFast,
    value: widget.turn == null ? 1 : 0,
    animationBehavior: ReduceMotion.behavior,
  );

  @override
  void initState() {
    super.initState();
    if (widget.turn != null) _run.forward();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    final curve = Interval(
      _wait.inMicroseconds / _run.duration!.inMicroseconds,
      1,
      curve: still ? MotionPlan.fade.curve : AppEasing.easePop,
    );
    return AnimatedBuilder(
      animation: _run,
      child: widget.child,
      builder: (context, child) {
        final shown = curve.transform(_run.value);
        return Opacity(
          opacity: shown.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: still
                ? 1
                : PhotoAskAmounts.popFrom +
                      (1 - PhotoAskAmounts.popFrom) * shown,
            child: child,
          ),
        );
      },
    );
  }
}
