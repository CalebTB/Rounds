import '../launch/launch_check.dart';
import 'app_routes.dart';
import 'app_tabs.dart';

/// Where the router sends someone, given where the [launch]'s checks stand
/// (Sprint 15). Returns null to stay put. It comes before sign-in: the
/// connection, then the version, then `authRedirect`.
///
/// - No connection and Update required: every place leads to their screen.
/// - Checking and clear: their screens lead to the first tab, from where
///   sign-in and the setup gate take over; everywhere else stays.
String? launchRedirect({
  required LaunchCheck launch,
  required String location,
}) {
  final stop = switch (launch) {
    LaunchCheck.noConnection => AppRoutes.noConnection,
    LaunchCheck.updateRequired => AppRoutes.updateRequired,
    LaunchCheck.checking || LaunchCheck.clear => null,
  };
  if (stop != null) return location == stop ? null : stop;
  return isLaunchStop(location) ? appTabs.first.path : null;
}

/// Whether [location] is one of the launch's own screens, which sign-in
/// and the setup gate leave alone.
bool isLaunchStop(String location) =>
    location == AppRoutes.noConnection || location == AppRoutes.updateRequired;
