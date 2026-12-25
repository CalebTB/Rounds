import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Your note landing on the card (Motion 34, "Your note lands", `sLand`):
/// as the field fades back in it comes down `space-6` from above, turned
/// three times `tilt-lg` the other way, and settles into its own tilt on
/// `ease-settle` over `durationBase`, fading in as it comes. Its words
/// never change size.
///
/// It lands once, when it is first built with [lands] on. With Reduce
/// Motion on it only fades in where it sits, over `durationFast`.
class NoteLanding extends StatefulWidget {
  const NoteLanding({super.key, required this.lands, required this.child});

  final bool lands;
  final Widget child;

  @override
  State<NoteLanding> createState() => _NoteLandingState();
}

class _NoteLandingState extends State<NoteLanding>
    with SingleTickerProviderStateMixin {
  /// Motion 34: the note waits for the field and the button to fade out.
  static const _wait = AppDurations.durationFast;

  late final AnimationController _land = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    value: widget.lands ? 0 : 1,
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !widget.lands) return;
    _started = true;
    _land.duration = ReduceMotion.isOn(context)
        ? AppDurations.durationFast
        : _wait + AppDurations.durationBase;
    _land.forward();
  }

  @override
  void dispose() {
    _land.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ReduceMotion.isOn(context)) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: _land, curve: MotionPlan.fade.curve),
        child: widget.child,
      );
    }
    final total = _wait + AppDurations.durationBase;
    final settle = CurvedAnimation(
      parent: _land,
      curve: Interval(
        _wait.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppEasing.easeSettle,
      ),
    );
    return AnimatedBuilder(
      animation: settle,
      builder: (context, child) {
        final away = 1 - settle.value;
        return Opacity(
          opacity: settle.value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, -AppSpacing.space6 * away),
            child: Transform.rotate(
              angle: -3 * AppAngles.tiltLg * away,
              child: child,
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}
