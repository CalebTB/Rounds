import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/push_page.dart';
import '../sign/birthday_sign_route.dart';
import 'chip_in_screen.dart';

/// The gift chip-in's segment under the birthday plan's path
/// (`AppRoutes.birthdayPlanPattern`).
const chipInSegment = 'chip-in';

/// Where the gift chip-in of [planId] is, over its plan in [tabRoot]:
/// Crew or Home.
String chipInLocation(String tabRoot, String planId) =>
    '${AppRoutes.birthdayPlan(tabRoot, planId)}/$chipInSegment';

/// Sent as the `extra` of a push to [chipInLocation] when a form that
/// covers the plan is about to slide away: the chip-in is there at once
/// behind it, rather than sliding in as the form slides out.
enum ChipInArrival { inPlace }

/// The gift chip-in's route (V2BdayChipIn; bday-3, Part B): pushed over
/// the birthday plan in the tab it was opened in, keeping the tab bar
/// (Motion 10).
///
/// The plan page's route lists it among its `routes`, beside
/// `birthdaySignRoute()` (`lib/core/navigation/app_tabs.dart`).
GoRoute chipInRoute() => GoRoute(
  path: chipInSegment,
  pageBuilder: (context, state) => pushPage(
    state,
    ChipInScreen(
      planId: state.pathParameters[AppRoutes.planIdParameter]!,
      tabRoot: birthdayTabRoot(state.matchedLocation),
    ),
    inPlace: state.extra == ChipInArrival.inPlace,
  ),
);
