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
///
/// [curve] is for a page whose own motion draws another one, both rising
/// and leaving, as Motion 66 does for Buy Rounds+.
RisePage<void> risePage(
  GoRouterState state,
  Widget child, {
  Curve curve = AppEasing.easeGlide,
}) => RisePage<void>(
  key: state.pageKey,
  name: state.name,
  curve: curve,
  child: child,
);

/// The page [risePage] makes.
class RisePage<T> extends Page<T> {
  const RisePage({
    super.key,
    super.name,
    this.curve = AppEasing.easeGlide,
    required this.child,
  });

  /// What it moves on, from its start to its end, each way.
  final Curve curve;

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _RiseRoute<T>(
    this,
    reduceMotion: ReduceMotion.isOn(context),
    scrim: context.colors.scrim,
  );
}

class _RiseRoute<T> extends PageRoute<T>
    with KeepsMotionLength<T>, ThemedScrim<T> {
  _RiseRoute(
    RisePage<T> page, {
    required this.reduceMotion,
    required Color scrim,
  }) : super(settings: page, fullscreenDialog: true) {
    startScrim(scrim);
  }

  final bool reduceMotion;

  RisePage<T> get _page => settings as RisePage<T>;

  MotionPlan get _plan => reduceMotion
      ? MotionPlan.fade
      : MotionPlan(duration: AppDurations.durationBase, curve: _page.curve);

  /// Where the page is on its way. Leaving, the animation runs backwards,
  /// so the curve is turned round to still start and end as it is drawn.
  late final CurvedAnimation _place = CurvedAnimation(
    parent: animation!,
    curve: _plan.curve,
    reverseCurve: _plan.crossfade ? null : _plan.curve.flipped,
  );

  @override
  Duration get transitionDuration => _plan.duration;

  @override
  Duration get reverseTransitionDuration => _plan.duration;

  @override
  Curve get barrierCurve =>
      // The scrim runs its curve backwards as the page leaves, so it keeps
      // the one that reads the same both ways.
      _plan.crossfade ? _plan.curve : AppEasing.easeGlide;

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
    Semantics(scopesRoute: true, explicitChildNodes: true, child: _page.child),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (_plan.crossfade) return FadeTransition(opacity: _place, child: child);
    return SlideTransition(
      position: _place.drive(
        Tween(begin: const Offset(0, 1), end: Offset.zero),
      ),
      child: child,
    );
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }
}
