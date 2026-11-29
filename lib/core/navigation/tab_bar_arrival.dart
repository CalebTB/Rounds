import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// The tab bar's part of Motion 23 · First arrival on Home: on the first
/// Home after starting or joining a group it slides up from below, on
/// `easeSettle` in `durationBase`, once the last setup step has faded
/// (`durationFast`) and three blocks of Home have started rising
/// (`durationStagger` each).
///
/// Every other time, and with Reduce Motion on, it is simply there: the
/// tabs' own fade brings it in.
class TabBarArrival extends StatefulWidget {
  const TabBarArrival({super.key, required this.arriving, required this.child});

  /// True on the first arrival only.
  final bool arriving;
  final Widget child;

  @override
  State<TabBarArrival> createState() => _TabBarArrivalState();
}

class _TabBarArrivalState extends State<TabBarArrival>
    with SingleTickerProviderStateMixin {
  static final Duration _wait =
      AppDurations.durationFast + AppDurations.durationStagger * 3;

  late final AnimationController _slide = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: _wait + AppDurations.durationBase,
  );

  late final Animation<double> _up = _slide.drive(
    CurveTween(
      curve: Interval(
        _wait.inMicroseconds / _slide.duration!.inMicroseconds,
        1,
        curve: AppEasing.easeSettle,
      ),
    ),
  );

  @override
  void initState() {
    super.initState();
    if (widget.arriving) {
      _slide.forward();
    } else {
      _slide.value = 1;
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ReduceMotion.isOn(context)) return widget.child;
    return AnimatedBuilder(
      animation: _up,
      builder: (context, child) => FractionalTranslation(
        translation: Offset(0, 1 - _up.value),
        child: child,
      ),
      child: widget.child,
    );
  }
}
