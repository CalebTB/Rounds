import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The split screen's way up and down (Motion 70, and Motion 10's "Sheet
/// up", as every form opened with Cancel): from the bottom on `easeGlide`
/// in `durationBase` while the scrim fades in, over the whole screen, tab
/// bar and all, and back the way it came. With Reduce Motion on it is the
/// fast crossfade.
///
/// It is pushed rather than routed by a path, because the page that opens
/// it waits for `completed`: that is once it is all the way down.
class PassSplitRoute extends PageRoute<void>
    with KeepsMotionLength<void>, ThemedScrim<void> {
  PassSplitRoute(BuildContext context, {required this.builder})
    : _plan = ReduceMotion.plan(
        context,
        duration: AppDurations.durationBase,
        curve: AppEasing.easeGlide,
      ),
      _themes = InheritedTheme.capture(
        from: context,
        to: Navigator.of(context, rootNavigator: true).context,
      ),
      super(fullscreenDialog: true) {
    startScrim(context.colors.scrim);
  }

  final WidgetBuilder builder;
  final MotionPlan _plan;
  final CapturedThemes _themes;

  @override
  Duration get transitionDuration => _plan.duration;

  @override
  Duration get reverseTransitionDuration => _plan.duration;

  @override
  Curve get barrierCurve => _plan.curve;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => watchScrim(
    Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: _themes.wrap(Builder(builder: builder)),
    ),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final eased = animation.drive(CurveTween(curve: _plan.curve));
    if (_plan.crossfade) return FadeTransition(opacity: eased, child: child);
    return SlideTransition(
      position: eased.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
      child: child,
    );
  }
}
