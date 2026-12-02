import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';

/// The root path of the tab a page at [context] sits in: the tab whose
/// navigator holds it. An Expense screen opens inside Money (from
/// Activity), or inside Home or Events over an event page (from its Costs
/// card), keeping the tab bar, and its back reads where it came from.
/// Money when no tab's navigator holds it.
String expenseTabRoot(BuildContext context) {
  final navigator = Navigator.of(context);
  final shell = StatefulNavigationShell.maybeOf(context)?.widget;
  for (final branch in shell?.route.branches ?? const <StatefulShellBranch>[]) {
    if (branch.navigatorKey.currentState == navigator) {
      return branch.defaultRoute?.path ?? AppRoutes.money;
    }
  }
  return AppRoutes.money;
}
