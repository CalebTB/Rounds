import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import '../widgets/motion/keeps_motion_length.dart';

/// A page that fades in over the one before, in `durationFast` with
/// nothing sliding, and has no back swipe.
///
/// For the places the setup gate moves a person between, which are not a
/// push from the right: the waiting place, Your profile and Join or start a
/// group when the gate opens them, and the tabs. Leaving Join for the tabs
/// fades this way (Motion 23, "The last sign-up step fades out", and "its
/// screens fade away and can't be swiped back to"). With Reduce Motion on
/// it is already the fast crossfade.
FadePage<void> fadePage(GoRouterState state, Widget child) =>
    FadePage<void>(key: state.pageKey, name: state.name, child: child);

/// The page [fadePage] makes.
///
/// When a screen is pushed over it (Motion 10, as Continue pushes Join over
/// Your profile), it drifts left and dims as any screen underneath does,
/// and comes back on Back or with the back swipe: the push hands it that
/// half (`AppPushTransitionsBuilder.delegatedTransition`). A fade over it,
/// such as the tabs arriving, leaves it still.
class FadePage<T> extends Page<T> {
  const FadePage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _FadeRoute<T>(this);
}

class _FadeRoute<T> extends PageRoute<T> with KeepsMotionLength<T> {
  _FadeRoute(FadePage<T> page) : super(settings: page);

  FadePage<T> get _page => settings as FadePage<T>;

  @override
  Duration get transitionDuration => AppDurations.durationFast;

  @override
  Duration get reverseTransitionDuration => AppDurations.durationFast;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// Only Motion 10's push moves it out of the way. Every pushed screen is
  /// a Material page drawn by the theme's push (`appPageTransitions`).
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is MaterialRouteTransitionMixin &&
      !(nextRoute as PageRoute<dynamic>).fullscreenDialog;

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
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: AppEasing.easeSettle)),
    child: child,
  );
}
