import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../widgets/motion/keeps_motion_length.dart';
import 'quiet_tab_reset.dart';

/// Motion 10's push for a route: the theme's push (`appPageTransitions`),
/// as a Material page draws it, on a route that keeps its length with the
/// phone's own Reduce Motion on (Sprint 2, decision 24). A plain
/// `GoRoute.builder` makes a Material page whose crossfade Flutter would
/// cut to a twentieth.
///
/// With [inPlace] it doesn't slide in: it is there at once, for a page
/// opened behind one that is about to slide away. It still slides out.
PushPage<void> pushPage(
  GoRouterState state,
  Widget child, {
  bool inPlace = false,
}) => PushPage<void>(
  key: state.pageKey,
  name: state.name,
  inPlace: inPlace,
  child: child,
);

/// A Material page whose route keeps its length (`KeepsMotionLength`).
class PushPage<T> extends MaterialPage<T> {
  const PushPage({
    super.key,
    super.name,
    this.inPlace = false,
    required super.child,
  });

  /// There at once, with no slide in.
  final bool inPlace;

  @override
  Route<T> createRoute(BuildContext context) => _PushRoute<T>(this);
}

class _PushRoute<T> extends PageRoute<T>
    with MaterialRouteTransitionMixin<T>, KeepsMotionLength<T> {
  _PushRoute(PushPage<T> page) : super(settings: page);

  PushPage<T> get _page => settings as PushPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';

  @override
  Duration get transitionDuration =>
      _page.inPlace ? Duration.zero : super.transitionDuration;

  /// Dropped as its tab comes back (`QuietTabReset`), it goes at once
  /// rather than slide away. The Material route reads this when it pops.
  @override
  Duration get reverseTransitionDuration => QuietTabReset.isOn(navigator)
      ? Duration.zero
      : super.reverseTransitionDuration;
}
