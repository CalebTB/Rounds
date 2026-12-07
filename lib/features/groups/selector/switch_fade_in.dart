import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';

/// Motion 18 with Reduce Motion on: the new group's Home fades in over
/// `durationFast`, with no movement. With [play] false, taken when it is
/// first built, it shows at once.
class SwitchFadeIn extends StatefulWidget {
  const SwitchFadeIn({super.key, required this.play, required this.child});

  final bool play;
  final Widget child;

  @override
  State<SwitchFadeIn> createState() => _SwitchFadeInState();
}

class _SwitchFadeInState extends State<SwitchFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: MotionPlan.fade.duration,
    value: widget.play ? 0 : 1,
  );

  late final CurvedAnimation _eased = CurvedAnimation(
    parent: _fade,
    curve: MotionPlan.fade.curve,
  );

  @override
  void initState() {
    super.initState();
    if (widget.play) _fade.forward();
  }

  @override
  void dispose() {
    _eased.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _eased, child: widget.child);
}
