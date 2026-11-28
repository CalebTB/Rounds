import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'edge_swipe_back.dart';
import 'push_under.dart';
import 'reduce_motion.dart';

/// Motion 10 for every platform, ready for the app's theme:
/// `AppTheme.light.copyWith(pageTransitionsTheme: appPageTransitions)`.
/// Every pushed page, the router's included, then needs nothing of its own.
final PageTransitionsTheme appPageTransitions = PageTransitionsTheme(
  builders: {
    for (final platform in TargetPlatform.values)
      platform: const AppPushTransitionsBuilder(),
  },
);

/// The page transition for every pushed screen (Motion 10): the next
/// screen slides in from the side on `easeGlide` in `durationBase` while
/// the one underneath drifts left and dims. Back plays it in reverse. On
/// iPhone a swipe from the left edge goes back, following the finger.
///
/// Use it through [appPageTransitions].
class AppPushTransitionsBuilder extends PageTransitionsBuilder {
  const AppPushTransitionsBuilder();

  @override
  Duration get transitionDuration => AppDurations.durationBase;

  /// Motion 10 draws Back at 400 ms; the nearest token is `durationBase`.
  @override
  Duration get reverseTransitionDuration => AppDurations.durationBase;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return AppPushTransition(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      followsFinger: route.popGestureInProgress,
      child: EdgeSwipeBack(route: route, child: child),
    );
  }

  /// The underneath half for a screen that isn't itself a pushed one, such
  /// as Your profile, which the setup gate fades in, under Join: Flutter
  /// hands it this, and it drifts left and dims as a pushed screen does. A
  /// pushed screen underneath plays its own [AppPushTransition] instead.
  @override
  DelegatedTransitionBuilder? get delegatedTransition => _under;

  static Widget? _under(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) {
    if (child == null) return null;
    return PushUnder(
      animation: secondaryAnimation,
      followsFinger: Navigator.maybeOf(context)?.userGestureInProgress ?? false,
      child: child,
    );
  }
}

/// Motion 10's push, or with Reduce Motion on, a `durationFast` crossfade
/// with nothing sliding or dimming.
class AppPushTransition extends StatefulWidget {
  const AppPushTransition({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
    this.followsFinger = false,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;

  /// True while a back swipe drives the transition: it tracks the finger
  /// instead of running on its curve.
  final bool followsFinger;

  @override
  State<AppPushTransition> createState() => _AppPushTransitionState();
}

class _AppPushTransitionState extends State<AppPushTransition> {
  late CurvedAnimation _fade;

  /// The share of the route's `durationBase` that a `durationFast` fade
  /// takes, so the crossfade runs for `durationFast` inside it.
  static final double _fastShare =
      AppDurations.durationFast.inMicroseconds /
      AppDurations.durationBase.inMicroseconds;

  @override
  void initState() {
    super.initState();
    _fade = _makeFade();
  }

  @override
  void didUpdateWidget(AppPushTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _fade.dispose();
      _fade = _makeFade();
    }
  }

  CurvedAnimation _makeFade() => CurvedAnimation(
    parent: widget.animation,
    curve: Interval(0, _fastShare, curve: AppEasing.easeSettle),
    reverseCurve: Interval(1 - _fastShare, 1, curve: AppEasing.easeSettle),
  );

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Animation<T> _along<T>(Animation<double> parent, Animatable<T> tween) {
    if (widget.followsFinger) return parent.drive(tween);
    return parent.drive(tween.chain(CurveTween(curve: AppEasing.easeGlide)));
  }

  @override
  Widget build(BuildContext context) {
    if (ReduceMotion.isOn(context)) {
      return FadeTransition(
        opacity: widget.followsFinger ? widget.animation : _fade,
        child: widget.child,
      );
    }
    // The secondary animation runs while this screen is the one underneath:
    // it drifts left and dims as the next one covers it.
    return PushUnder(
      animation: widget.secondaryAnimation,
      followsFinger: widget.followsFinger,
      child: SlideTransition(
        position: _along(
          widget.animation,
          Tween(begin: const Offset(1, 0), end: Offset.zero),
        ),
        textDirection: Directionality.of(context),
        child: widget.child,
      ),
    );
  }
}
