import 'package:go_router/go_router.dart';

import '../widgets/widgets.dart';
import 'app_tabs.dart';

/// What lies under a screen opened over the tabs with a push, such as
/// Create event or Edit event: the tab it was opened from, and that tab's
/// toasts.
///
/// Both are read from the router. A pushed screen is left out of the
/// location the router reports (`RouteMatchList.uri`), so that location
/// is the tab's, and the tab's own navigator sits inside the app shell's
/// toast host.
abstract final class UnderTheForm {
  /// The path of the tab under [router]'s top screen, such as
  /// `AppRoutes.events`. The first tab when there is none under it, for a
  /// screen opened straight from a link.
  static String tabRoot(GoRouter router) {
    final path = router.routerDelegate.currentConfiguration.uri.path;
    for (final tab in appTabs) {
      if (path == tab.path || path.startsWith('${tab.path}/')) return tab.path;
    }
    return appTabs.first.path;
  }

  /// Whether a screen covers the tabs once the one that just closed is
  /// gone, as a crew chat does. A page of a tab can't be pushed over that:
  /// the app goes to the page instead, and the screen closes.
  static bool tabsCovered(GoRouter router) =>
      router.routerDelegate.currentConfiguration.matches.lastOrNull
          is! ShellRouteMatch;

  /// The toasts of the tab under [router]'s top screen, so a screen can
  /// say something there as it closes. Null when no tab is under it.
  static ToastController? toasts(GoRouter router) {
    for (final match in router.routerDelegate.currentConfiguration.matches) {
      if (match is ShellRouteMatch) {
        final tab = match.navigatorKey.currentContext;
        return tab == null ? null : ToastHost.maybeOf(tab);
      }
    }
    return null;
  }
}
