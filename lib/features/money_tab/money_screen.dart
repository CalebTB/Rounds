import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../groups/selector/group_selector.dart';
import '../money/money_scope.dart';
import 'live_money_overview.dart';
import 'money_skeleton.dart';
import 'money_body.dart';

/// The Money tab (MvpMoney, MvpMoneyEmpty, MvpMoneySquare): "Money" pinned
/// in the top bar with the "+" that opens Add expense and your avatar,
/// then the two totals, You owe, Owed to you and Activity on one
/// scrolling screen (`MoneyView`). With no costs at all it is the empty
/// state, whose Add an expense opens Add expense too; once a cost lands the
/// two crossfade.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// the error state with Try again (`LoadView`). Pull down to refresh
/// (Motion 13): what shows stays while it does, and when that fails a
/// toast says so. While the tab shows, costs and shares are heard live
/// (`liveMoneyOverviewProvider`, `WhileShown`), so a friend's new cost or
/// payment shows without a pull down. Offline, Pay and Nudge are off.
///
/// Faces take their colours from the group (`crewGroupProvider`), so the
/// tab waits for both reads before it shows (`MoneyBody`).
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    void addExpense() => unawaited(context.push(AppRoutes.newExpense()));
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabMoney,
        actions: [
          AppIconButton(
            icon: AppIcons.plus,
            semanticLabel: strings.moneyTabAddExpense,
            onPressed: addExpense,
          ),
          const AccountButton(),
        ],
        selector: groupSelectorOf(ref),
      ),
      body: groupId == null
          ? const MoneySkeleton()
          : WhileShown(
              listen: liveMoneyOverviewProvider,
              child: MoneyBody(
                key: ValueKey(groupId),
                scope: MoneyScope.group(groupId),
                tabRoot: AppRoutes.money,
                onAddExpense: addExpense,
              ),
            ),
    );
  }
}
