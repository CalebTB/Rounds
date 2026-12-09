import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../l10n/generated/app_localizations.dart';

/// The tab an event page sits in: it opens inside the tab it was opened
/// from, Home, Events or, from a circle's Coming up, Crew (Sprint 16.5),
/// keeping the tab bar, and its back button names that tab and goes back
/// to it (MvpEvent, "‹ Events").
///
/// A one-off's Event tab (Sprint 17) is its event page itself: what that
/// page opens, the bring list or the Secret Santa, opens inside it.
enum EventTab {
  home(AppRoutes.home),
  events(AppRoutes.events),
  crew(AppRoutes.crew),
  oneOff(AppRoutes.oneOffEvent);

  const EventTab(this.root);

  /// The tab's root path.
  final String root;

  /// The tab's name, as the back button reads it.
  String title(AppLocalizations strings) => switch (this) {
    EventTab.home => strings.tabHome,
    EventTab.events => strings.tabEvents,
    EventTab.crew => strings.tabCrew,
    EventTab.oneOff => strings.oneOffTabEvent,
  };

  /// The tab the page at [context] is in: the tab whose navigator holds
  /// it, Home's, Crew's or else Events'. It holds both for the page the router
  /// pushes (`AppRoutes.eventOn`) and for one an event card opens over its
  /// tab, as Motion 14's container transform does, and for a page kept
  /// under another tab while that one shows.
  static EventTab of(BuildContext context) {
    final navigator = Navigator.of(context);
    final shell = StatefulNavigationShell.maybeOf(context)?.widget;
    for (final branch
        in shell?.route.branches ?? const <StatefulShellBranch>[]) {
      if (branch.navigatorKey.currentState == navigator) {
        final root = branch.defaultRoute?.path;
        return EventTab.values.firstWhere(
          (tab) => tab.root == root,
          orElse: () => EventTab.events,
        );
      }
    }
    return EventTab.events;
  }
}
