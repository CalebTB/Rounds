import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../l10n/generated/app_localizations.dart';

/// The tab Settle up or Owed to you sits in: each opens inside the tab it
/// was opened from, keeping the tab bar, and its back button names that
/// tab and goes back to it (MvpSettle, "‹ Money").
enum BalanceTab {
  home(AppRoutes.home),
  events(AppRoutes.events),
  crew(AppRoutes.crew),
  money(AppRoutes.money),

  /// A one-off's Money tab (Sprint 17).
  oneOffMoney(AppRoutes.oneOffMoney);

  const BalanceTab(this.root);

  /// The tab's root path.
  final String root;

  /// The tab's name, as the back button reads it.
  String title(AppLocalizations strings) => switch (this) {
    BalanceTab.home => strings.tabHome,
    BalanceTab.events => strings.tabEvents,
    BalanceTab.crew => strings.tabCrew,
    BalanceTab.money || BalanceTab.oneOffMoney => strings.tabMoney,
  };

  /// Whether a cost's Expense screen opens inside this tab
  /// (`AppRoutes.expenseOn`): every tab with money pages but Crew.
  bool get opensExpenses => this != BalanceTab.crew;

  /// The tab whose navigator holds the page at [context]; Money when none
  /// is found, as in a test that shows the screen on its own.
  static BalanceTab of(BuildContext context) {
    final navigator = Navigator.maybeOf(context);
    final shell = StatefulNavigationShell.maybeOf(context)?.widget;
    for (final branch
        in shell?.route.branches ?? const <StatefulShellBranch>[]) {
      if (navigator != null && branch.navigatorKey.currentState == navigator) {
        final path = branch.defaultRoute?.path;
        for (final tab in values) {
          if (tab.root == path) return tab;
        }
      }
    }
    return BalanceTab.money;
  }
}
