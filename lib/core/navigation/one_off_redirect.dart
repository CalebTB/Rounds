import 'app_routes.dart';

/// Where the router sends someone set up, between a group's tabs and a
/// one-off's (Sprint 17): inside a one-off ([inOneOff]) a group tab's
/// place leads to the one-off's Event tab; outside one, a one-off's place
/// leads to Home. Anything else, and the right tabs, stay put (null).
String? oneOffRedirect({required bool inOneOff, required String location}) {
  if (inOneOff && AppRoutes.isGroupTabs(location)) return AppRoutes.oneOffEvent;
  if (!inOneOff && AppRoutes.isOneOff(location)) return AppRoutes.home;
  return null;
}
