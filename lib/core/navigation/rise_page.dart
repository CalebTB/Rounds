import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import '../widgets/widgets.dart';

/// A page for a form opened with Cancel, such as Create event: it rises
/// from the bottom over the screen it was opened from, full screen, as
/// iPhone presents such a form, and leaves the way it came.
///
/// Motion 10 opens New event this way, "Sheet up": on `easeGlide` in
/// `durationBase`, while the scrim fades in behind it. As with every sheet
/// since Sprint 0, the screen behind doesn't sink back. Motion 10 draws it
/// leaving in 350 ms; the nearest token is `durationBase`, as the sheet's
/// is. It isn't a push, so it has no back swipe from the edge: Cancel
/// closes it, and on Android so does the back button. With Reduce Motion
/// on it is the fast crossfade.
RisePage<void> risePage(GoRouterState state, Widget child) =>
    RisePage<void>(key: state.pageKey, name: state.name, child: child);

/// The page [risePage] makes.
class RisePage<T> extends Page<T> {
  const RisePage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _RiseRoute<T>(
    this,
    reduceMotion: ReduceMotion.isOn(context),
    scrim: context.colors.scrim,
  );
}

class _RiseRoute<T> extends PageRoute<T> with KeepsMotionLength<T> {
  _RiseRoute(
    RisePage<T> page, {
    required this.reduceMotion,
    required this.scrim,
  }) : super(settings: page, fullscreenDialog: true);

  final bool reduceMotion;
  final Color scrim;

  RisePage<T> get _page => settings as RisePage<T>;

  MotionPlan get _plan => reduceMotion
      ? MotionPlan.fade
      : const MotionPlan(
          duration: AppDurations.durationBase,
          curve: AppEasing.easeGlide,
        );

  @override
  Duration get transitionDuration => _plan.duration;

  @override
  Duration get reverseTransitionDuration => _plan.duration;

  @override
  Color? get barrierColor => scrim;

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
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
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
