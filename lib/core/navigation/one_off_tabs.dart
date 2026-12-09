import '../../features/one_offs/screen/one_off_event_tab.dart';
import '../../features/one_offs/screen/one_off_guests_tab.dart';
import '../../features/one_offs/screen/one_off_money_tab.dart';
import '../../features/one_offs/screen/one_off_settings_tab.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'app_tabs.dart';

/// A one-off's tabs, in order (Sprint 17; V2OneOffInside): Event, Guests,
/// Money and Settings, and no +. The tab bar and the router read it as
/// they read [appTabs], in a shell of its own under `AppRoutes.oneOff`.
///
/// The Event tab is the one-off's event page, with what it opens inside
/// it, its chat covering the tab bar. Your profile opens inside each tab.
final oneOffTabs = <AppTab>[
  AppTab(
    path: AppRoutes.oneOffEvent,
    label: (s) => s.oneOffTabEvent,
    icon: AppIcons.tabEvents,
    currentIcon: AppIcons.tabEventsCurrent,
    root: (_) => const OneOffEventTab(),
    routes: eventTabPages(),
    coveringRoutes: eventCoveringPages,
  ),
  AppTab(
    path: AppRoutes.oneOffGuests,
    label: (s) => s.oneOffTabGuests,
    icon: AppIcons.tabCrew,
    currentIcon: AppIcons.tabCrewCurrent,
    root: (_) => const OneOffGuestsTab(),
    routes: youPages(),
  ),
  AppTab(
    path: AppRoutes.oneOffMoney,
    label: (s) => s.tabMoney,
    icon: AppIcons.tabMoney,
    currentIcon: AppIcons.tabMoneyCurrent,
    root: (_) => const OneOffMoneyTab(),
    routes: [...moneyPages(), ...youPages()],
  ),
  AppTab(
    path: AppRoutes.oneOffSettings,
    label: (s) => s.oneOffTabSettings,
    icon: AppIcons.tabSettings,
    currentIcon: AppIcons.tabSettingsCurrent,
    root: (_) => const OneOffSettingsTab(),
    routes: youPages(),
  ),
];
