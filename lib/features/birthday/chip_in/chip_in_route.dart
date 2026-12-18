import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/push_page.dart';
import 'chip_in_screen.dart';

/// The gift chip-in's segment under the birthday plan's path
/// (`AppRoutes.birthdayPlanPattern`).
const chipInSegment = 'chip-in';

/// Where the gift chip-in of [planId] is, over its plan in [tabRoot]:
/// Crew or Home.
String chipInLocation(String tabRoot, String planId) =>
    '${AppRoutes.birthdayPlan(tabRoot, planId)}/$chipInSegment';

/// The gift chip-in's route (V2BdayChipIn; bday-3, Part B): pushed over
/// the birthday plan in the tab it was opened in, keeping the tab bar
/// (Motion 10).
///
/// The plan page's route lists it among its `routes`, beside
/// `birthdaySignRoute()` (`lib/core/navigation/app_tabs.dart`), which the
/// join adds.
GoRoute chipInRoute() => GoRoute(
  path: chipInSegment,
  pageBuilder: (context, state) => pushPage(
    state,
    ChipInScreen(
      planId: state.pathParameters[AppRoutes.planIdParameter]!,
      tabRoot: _tabRoot(state.matchedLocation),
    ),
  ),
);

/// The tab a birthday plan's page is in, from where it is: what comes
/// before its `birthday-plan` segment, Crew when there is none.
String _tabRoot(String location) {
  final at = location.indexOf('/${AppRoutes.birthdayPlanSegment}/');
  return at <= 0 ? AppRoutes.crew : location.substring(0, at);
}
