import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../l10n/generated/app_localizations.dart';

/// Where an event page sits: it opens inside the tab it was opened from,
/// Home, Events or, from a circle's Coming up, Crew (Sprint 16.5), keeping
/// the tab bar, and its back button names that tab and goes back to it
/// (MvpEvent, "‹ Events").
///
/// A one-off's Event tab (Sprint 17) is its event page itself: what that
/// page opens, the bring list or the Secret Santa, opens inside it.
///
/// Opened from a crew chat's event card, the page sits over that crew chat
/// instead, with no tab bar, as the chat has none ([EventTab.overCrewChat],
/// Caleb, Dec 15): what it opens opens over the crew chat too, and its back
/// names the crew chat.
@immutable
final class EventTab {
  const EventTab._(this.root, this._place);

  /// Over the crew chat of [groupId], opened over the tab at [tabRoot],
  /// Crew or Home (`AppRoutes.crewChatOn`).
  EventTab.overCrewChat({required String tabRoot, required String groupId})
    : root = AppRoutes.crewChatOn(tabRoot, groupId),
      _place = _Place.crewChat;

  static const home = EventTab._(AppRoutes.home, _Place.home);
  static const events = EventTab._(AppRoutes.events, _Place.events);
  static const crew = EventTab._(AppRoutes.crew, _Place.crew);
  static const oneOff = EventTab._(AppRoutes.oneOffEvent, _Place.oneOff);

  /// The tabs an event page is pushed in.
  static const _tabs = [home, events, crew, oneOff];

  /// The tab's root path, or the crew chat's: what the page's own pages
  /// open under, and where back goes when nothing is under the page.
  final String root;

  final _Place _place;

  /// The tab's name, or "Crew chat", as the back button reads it.
  String title(AppLocalizations strings) => switch (_place) {
    _Place.home => strings.tabHome,
    _Place.events => strings.tabEvents,
    _Place.crew => strings.tabCrew,
    _Place.oneOff => strings.oneOffTabEvent,
    _Place.crewChat => strings.crewChatTitle,
  };

  @override
  bool operator ==(Object other) => other is EventTab && other.root == root;

  @override
  int get hashCode => root.hashCode;

  /// Where the page at [context] sits: the place an [EventTabScope] above
  /// it names, as over a crew chat; else the tab whose navigator holds it,
  /// Home's, Crew's or else Events'. It holds both for the page the router
  /// pushes (`AppRoutes.eventOn`) and for one an event card opens over its
  /// tab, as Motion 14's container transform does, and for a page kept
  /// under another tab while that one shows.
  static EventTab of(BuildContext context) {
    if (EventTabScope.maybeOf(context) case final tab?) return tab;
    final navigator = Navigator.of(context);
    final shell = StatefulNavigationShell.maybeOf(context)?.widget;
    for (final branch
        in shell?.route.branches ?? const <StatefulShellBranch>[]) {
      if (branch.navigatorKey.currentState == navigator) {
        final root = branch.defaultRoute?.path;
        return _tabs.firstWhere(
          (tab) => tab.root == root,
          orElse: () => EventTab.events,
        );
      }
    }
    return EventTab.events;
  }
}

enum _Place { home, events, crew, oneOff, crewChat }

/// Names where the event page under it, and the pages it opens, sit when
/// no tab's navigator holds them: over a crew chat, on the router's root
/// navigator (`EventTab.overCrewChat`).
class EventTabScope extends InheritedWidget {
  const EventTabScope({super.key, required this.tab, required super.child});

  final EventTab tab;

  static EventTab? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EventTabScope>()?.tab;

  @override
  bool updateShouldNotify(EventTabScope oldWidget) => oldWidget.tab != tab;
}
