import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/app_tabs.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'search_from.dart';
import 'search_open_motion.dart';
import 'search_screen.dart';

/// Where the magnifying glass that opened search sits on the screen, for
/// the route to grow the field from (Motion 76). Passed as the route's
/// `extra`.
@immutable
class SearchOpening {
  const SearchOpening({required this.glass});

  /// The glass's circle, in the screen's own coordinates.
  final Rect glass;
}

/// A group's search (`AppRoutes.search`, search-1), over everything, on
/// the router's [root] navigator, with the event page a result opens, and
/// what that page opens, over it (`eventPagesOverSearch`), and the crew
/// chat a message opens (`crewChatOverSearch`). The router
/// lists it; how it opens is decided here (Motion 76).
GoRoute searchRoute(GlobalKey<NavigatorState> root) => GoRoute(
  path: AppRoutes.searchPattern,
  parentNavigatorKey: root,
  pageBuilder: (context, state) => SearchPage<void>(
    key: state.pageKey,
    name: state.name,
    glass: switch (state.extra) {
      SearchOpening(:final glass) => glass,
      _ => null,
    },
    child: SearchScreen(
      groupId: state.pathParameters[AppRoutes.groupIdParameter]!,
      from: SearchFrom.fromWire(
        state.uri.queryParameters[AppRoutes.searchFromQuery],
      ),
    ),
  ),
  routes: [...eventPagesOverSearch(root), crewChatOverSearch(root)],
);

/// The search page as Motion 76 opens it: the glass at [glass] grows into
/// the field on `easeSettle` in `durationBase` while the page fades in
/// over the screen behind in `durationFast`, and Cancel plays it back.
/// With Reduce Motion on, or with no [glass] to grow from, the page
/// crossfades in `durationFast`.
class SearchPage<T> extends Page<T> {
  const SearchPage({super.key, super.name, this.glass, required this.child});

  final Rect? glass;
  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) =>
      _SearchRoute<T>(this, reduceMotion: ReduceMotion.isOn(context));
}

class _SearchRoute<T> extends PageRoute<T> with KeepsMotionLength<T> {
  _SearchRoute(SearchPage<T> page, {required this.reduceMotion})
    : super(settings: page);

  final bool reduceMotion;

  /// Where the page's field sits, once it has said.
  final ValueNotifier<Rect?> _field = ValueNotifier(null);

  SearchPage<T> get _page => settings as SearchPage<T>;

  bool get _grows => !reduceMotion && _page.glass != null;

  @override
  Duration get transitionDuration =>
      _grows ? AppDurations.durationBase : AppDurations.durationFast;

  @override
  Duration get reverseTransitionDuration => transitionDuration;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// Motion 10's push moves it out of the way, as it does any screen
  /// underneath: a result's page is a Material page drawn by the theme's
  /// push (`appPageTransitions`).
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) =>
      nextRoute is MaterialRouteTransitionMixin &&
      !(nextRoute as PageRoute<dynamic>).fullscreenDialog;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: SearchOpenMotion(
      animation: animation,
      grows: _grows,
      glass: _page.glass,
      field: _field,
      child: _page.child,
    ),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final glass = _page.glass;
    if (reduceMotion || glass == null) {
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: AppEasing.easeSettle)),
        child: child,
      );
    }
    // The page's ground, the travelling pill, then the page itself with
    // no ground of its own (`SearchScreen`): the field's words show in
    // the pill as it grows.
    final fade = SearchPageFade(animation);
    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: fade,
          child: ColoredBox(color: context.colors.bg),
        ),
        GlassToField(animation: animation, glass: glass, field: _field),
        FadeTransition(opacity: fade, child: child),
      ],
    );
  }
}
