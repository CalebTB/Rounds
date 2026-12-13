import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'app_tabs.dart';
import 'one_off_tabs.dart';

/// The tab a page inside the tabs is on, from where it is: a tab's root, or
/// a page pushed inside it such as Your profile (`AppRoutes.youOn`), which
/// opens in whichever tab it was opened from, a group's or a one-off's
/// (Sprint 17). The first tab when the page is outside them.
///
/// Read it in a build or a tap, under the router.
AppTab tabOfPage(BuildContext context) {
  final location = GoRouterState.of(context).matchedLocation;
  return [...appTabs, ...oneOffTabs].firstWhere(
    (tab) => location == tab.path || location.startsWith('${tab.path}/'),
    orElse: () => appTabs.first,
  );
}
