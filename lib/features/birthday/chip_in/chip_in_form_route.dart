import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Pushes Start a chip-in over the whole screen, tab bar and all, and
/// returns what it pops with.
///
/// It slides in from the side (Motion 10's push), as the group card and
/// the wishlist do from the plan's other rows (Caleb, Dec 24), and leaves
/// the way it came, by Cancel, Android's back button or a swipe from
/// iPhone's left edge. With Reduce Motion on it is the fast crossfade.
Future<T?> pushChipInForm<T>(BuildContext context, WidgetBuilder builder) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    _PushedFormRoute<T>(
      builder: builder,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

class _PushedFormRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T>, KeepsMotionLength<T> {
  _PushedFormRoute({required this.builder, required this.themes});

  final WidgetBuilder builder;
  final CapturedThemes themes;

  @override
  bool get maintainState => true;

  @override
  Widget buildContent(BuildContext context) =>
      themes.wrap(Builder(builder: builder));
}

/// Shows the organiser's Change the chip-in over the whole screen, tab bar
/// and all, and returns what it pops with.
///
/// It comes as every form opened with Cancel does (`risePage`, Motion 10's
/// "Sheet up"): up from the bottom on `easeGlide` in `durationBase` while
/// the scrim fades in, leaving the way it came; Cancel closes it, and on
/// Android so does the back button. With Reduce Motion on it is the fast
/// crossfade. The chip-in opens it from its pencil, so it is pushed here
/// rather than routed by its own path.
Future<T?> showChipInForm<T>(BuildContext context, WidgetBuilder builder) {
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push(
    _FormRoute<T>(
      builder: builder,
      reduceMotion: ReduceMotion.isOn(context),
      scrim: context.colors.scrim,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
    ),
  );
}

class _FormRoute<T> extends PageRoute<T>
    with KeepsMotionLength<T>, ThemedScrim<T> {
  _FormRoute({
    required this.builder,
    required this.reduceMotion,
    required Color scrim,
    required this.themes,
  }) : super(fullscreenDialog: true) {
    startScrim(scrim);
  }

  final WidgetBuilder builder;
  final bool reduceMotion;
  final CapturedThemes themes;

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
      child: themes.wrap(Builder(builder: builder)),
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
