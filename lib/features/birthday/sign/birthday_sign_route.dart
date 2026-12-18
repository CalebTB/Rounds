import 'package:go_router/go_router.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/push_page.dart';
import 'birthday_sign_screen.dart';

/// Sign the group card's route (`AppRoutes.birthdaySign`): the `sign`
/// segment under the birthday plan's path (`AppRoutes.birthdayPlanPattern`)
/// in the tab it was opened in, pushed keeping the tab bar (Motion 10).
///
/// The plan page's route (Part B's) lists it among its `routes`; the join
/// puts the two together.
GoRoute birthdaySignRoute() => GoRoute(
  path: AppRoutes.birthdaySignSegment,
  pageBuilder: (context, state) => pushPage(
    state,
    BirthdaySignScreen(
      planId: state.pathParameters[AppRoutes.planIdParameter]!,
      tabRoot: birthdayTabRoot(state.matchedLocation),
    ),
  ),
);

/// The tab a birthday plan's page is in, from where it is: what comes
/// before its `birthday-plan` segment, Crew when there is none.
String birthdayTabRoot(String location) {
  final at = location.indexOf('/${AppRoutes.birthdayPlanSegment}/');
  return at <= 0 ? AppRoutes.crew : location.substring(0, at);
}
