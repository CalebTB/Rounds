import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/account_button.dart';
import '../../../core/config/app_config.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/setup/setup_gate.dart';
import '../../../core/state/while_shown.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../groups/selector/group_selector.dart';
import '../../inbox/bell_button.dart';
import '../../money/money_scope.dart';
import '../../money_tab/live_money_overview.dart';
import '../../money_tab/money_body.dart';
import '../../money_tab/money_skeleton.dart';

/// A one-off's Money tab (V2OneOffMoney, Sprint 17): the selector with the
/// bell, the "+" that opens Add expense on this event and your profile
/// circle beside it, as on the one-off's other tabs (Caleb, Dec 13), then
/// "Money".
/// Under them it is the Money tab's own body for this event alone
/// (`MoneyBody`, `MoneyScope.event`): "No costs yet" with Add an expense,
/// then the costs, who owes whom and settling up, which open inside this
/// tab. A cost is split evenly between the accounts going: web guests
/// aren't in a split until Sprint 21.
class OneOffMoneyTab extends ConsumerWidget {
  const OneOffMoneyTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final eventId = ref.watch(currentOneOffIdProvider);
    void addExpense() =>
        unawaited(context.push(AppRoutes.newExpense(eventId: eventId)));
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabMoney,
        selector: Row(
          spacing: AppSpacing.space3,
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: groupSelectorOf(ref) ?? const SizedBox.shrink(),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BellButton(),
                AppIconButton(
                  icon: AppIcons.plus,
                  semanticLabel: strings.moneyTabAddExpense,
                  onPressed: eventId == null ? null : addExpense,
                ),
                const AccountButton(),
              ],
            ),
          ],
        ),
      ),
      body: eventId == null
          ? const MoneySkeleton()
          : WhileShown(
              listen: liveMoneyOverviewProvider,
              child: MoneyBody(
                key: ValueKey(eventId),
                scope: MoneyScope.event(eventId),
                tabRoot: AppRoutes.oneOffMoney,
                onAddExpense: addExpense,
                emptyMessage: strings.oneOffMoneyEmptyMessage(
                  AppConfig.appName,
                ),
              ),
            ),
    );
  }
}
