import 'package:material_ui/material_ui.dart';

import '../../features/crew/crew_screen.dart';
import '../../features/events/events_screen.dart';
import '../../features/home/home_screen.dart';
import '../../l10n/generated/app_localizations.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';

/// One tab: where it lives, what the tab bar shows, and its root screen.
@immutable
class AppTab {
  const AppTab({
    required this.path,
    required this.label,
    required this.icon,
    required this.currentIcon,
    required this.root,
  });

  final String path;
  final String Function(AppLocalizations strings) label;
  final AppIcons icon;
  final AppIcons currentIcon;
  final WidgetBuilder root;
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
  ),
];
