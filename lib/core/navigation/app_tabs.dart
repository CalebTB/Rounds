import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/crew/crew_screen.dart';
import '../../features/crew/invite_screen.dart';
import '../../features/events/events_screen.dart';
import '../../features/home/home_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';

/// One tab: where it lives, what the tab bar shows, its root screen and
/// the screens pushed inside it, which keep the tab bar.
@immutable
class AppTab {
  const AppTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.currentIcon,
    required this.root,
    this.routes = const [],
  });

  final String path;
  final String Function(AppLocalizations strings) label;
  final AppIcons icon;
  final AppIcons currentIcon;
  final WidgetBuilder root;

  /// The screens pushed inside this tab, by paths under [path].
  final List<RouteBase> routes;
}

/// The tabs, in order. The one list: the tab bar and the router both read
/// it, so Money is one more entry in its own sprint. The first tab is
/// where signing in lands.
final appTabs = <AppTab>[
  AppTab(
    path: AppRoutes.home,
    label: (s) => s.tabHome,
    icon: AppIcons.tabHome,
    currentIcon: AppIcons.tabHomeCurrent,
    root: (_) => const HomeScreen(),
  ),
  AppTab(
    path: AppRoutes.events,
    label: (s) => s.tabEvents,
    icon: AppIcons.tabEvents,
    currentIcon: AppIcons.tabEventsCurrent,
    root: (_) => const EventsScreen(),
  ),
  AppTab(
    path: AppRoutes.crew,
    label: (s) => s.tabCrew,
    icon: AppIcons.tabCrew,
    currentIcon: AppIcons.tabCrewCurrent,
    root: (_) => const CrewScreen(),
    routes: [
      GoRoute(
        path: AppRoutes.inviteSegment,
        builder: (context, state) => const InviteScreen(),
      ),
    ],
  ),
];
