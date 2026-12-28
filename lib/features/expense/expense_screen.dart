import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/expense_back.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/cost_kind.dart';
import '../money/money_crew.dart';
import '../money/money_failure.dart';
import '../money/money_providers.dart';
import '../pass_split/pass_cost_menu.dart';
import 'expense_skeleton.dart';
import 'expense_tab_root.dart';
import 'expense_view.dart';
import 'live_expense.dart';

/// One cost (MvpExpense, MvpExpenseMine): who is in and who has paid,
/// pushed inside the tab it was opened from, keeping the tab bar. Back
/// names where it goes ([back]): the event's title from the event page's
/// Costs card (MvpExpense's "‹ Friendsgiving"), "Owed to you" from Owed
/// to you, "Chat" over the event's chat from the grey line that names it,
/// and otherwise the tab: "Money" from Activity, "Home" from the bell or a
/// push.
///
/// Its payer, while nobody else has paid, has the pencil in the top bar,
/// opening the form to change or delete it (`AppRoutes.editExpense`); no
/// board draws that state. Once someone has paid, nobody can change it.
/// A Rounds+ pass's cost has its own menu there instead, for whoever bought
/// it (`PassCostMenu`, V2PlusCost).
///
/// The first load shows the skeleton after the quiet wait, and a failed
/// one the error state with Try again (`LoadView`). A cost that was
/// deleted, or that the signed-in person can't see any more, says so and
/// offers the way back. Pull down to refresh. While it shows, changes are
/// heard live (`liveExpenseProvider`, `WhileShown`), so a share marked paid
/// turns to Paid, and a deleted cost says so, without a pull down.
class ExpenseScreen extends ConsumerWidget {
  const ExpenseScreen({super.key, required this.expenseId, this.back});

  final String expenseId;

  /// What it was opened from, when back names something other than the
  /// tab.
  final ExpenseBack? back;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final root = expenseTabRoot(context);
    // Inside a one-off, its people with accounts (Sprint 17).
    final scope = ref.watch(moneyScopeProvider);
    final crewOf = moneyCrewOf(scope);
    final me = ref.watch(currentPersonProvider)?.id;
    final expense = ref.watch(expenseProvider(expenseId));
    final crew = crewOf == null ? null : ref.watch(crewOf);
    final balances = ref.watch(moneyOverviewProvider).value;
    final gone = _isGone(expense.error);
    final shown = gone ? null : expense.value;
    final pass = expense.value?.kind == CostKind.pass;
    final tabTitle = switch (root) {
      AppRoutes.home => strings.tabHome,
      AppRoutes.events => strings.tabEvents,
      _ => strings.tabMoney,
    };
    final backTitle = switch (this.back) {
      ExpenseBack.event when !pass => expense.value?.eventTitle ?? tabTitle,
      ExpenseBack.owed => strings.expenseScreenBackOwed,
      ExpenseBack.chat => strings.chatTitle,
      ExpenseBack.event || null => tabTitle,
    };
    final expenseFailed = expense.hasError && !expense.hasValue || gone;
    final crewFailed = crew != null && crew.hasError && !crew.hasValue;
    final failed = expenseFailed || crewFailed;
    final mine = shown != null && shown.payerId == me;
    final editable = mine && !pass && !shown.locked;
    final zone = ref.watch(phoneTimeZoneProvider);

    void back() {
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      } else {
        context.go(root);
      }
    }

    return WhileShown(
      listen: liveExpenseProvider(expenseId),
      child: AppScreen(
        topBar: AppTopBar.pushed(
          parentTitle: backTitle,
          onBack: back,
          actions: [
            if (mine && pass) PassCostMenu(expenseId: expenseId),
            if (editable)
              AppIconButton(
                icon: AppIcons.edit,
                semanticLabel: strings.expenseScreenEdit,
                onPressed: () =>
                    unawaited(context.push(AppRoutes.editExpense(expenseId))),
              ),
          ],
        ),
        body: LoadView(
          hasContent: shown != null && (crew?.hasValue ?? false) && me != null,
          failed: failed,
          // Once something failed, only its own retry counts as working.
          working: failed
              ? (expenseFailed && expense.isLoading && !gone) ||
                    (crewFailed && crew.isLoading)
              : expense.isLoading || (crew?.isLoading ?? false),
          onRefresh: () => Future.wait([
            ref.refresh(expenseProvider(expenseId).future),
            ?refreshMoneyCrew(ref, scope),
          ]),
          content: (context) => ExpenseView(
            expense: shown!,
            crew: crew!.requireValue,
            me: me!,
            nudgedAt: (id) => balances?.balanceWith(id)?.nudgedAt,
            tabRoot: root,
            groupId: scope?.groupId,
            zone: zone,
            today: zone.dayOf(ref.watch(clockProvider).now()),
          ),
          loading: (context) => const ExpenseSkeleton(),
          failure: (context, {required onRetry, required retrying}) =>
              AppCenteredBody(
                child: gone
                    ? ErrorState.wayBack(
                        title: strings.expenseScreenNotFoundTitle,
                        message: strings.expenseScreenNotFoundMessage,
                        backLabel: strings.expenseScreenNotFoundBack(backTitle),
                        onBack: back,
                      )
                    : ErrorState(
                        title: strings.expenseScreenLoadFailedTitle,
                        message: strings.expenseScreenLoadFailedMessage,
                        retrying: retrying,
                        onRetry: onRetry,
                      ),
              ),
          // Whatever isn't here yet: what failed, or what ran too long.
          onRetry: () {
            if (!expense.hasValue || expense.hasError) {
              ref.invalidate(expenseProvider(expenseId));
            }
            if (!(crew?.hasValue ?? false)) retryMoneyCrew(ref, scope);
          },
        ),
      ),
    );
  }

  /// A cost deleted, or one the signed-in person can't see any more:
  /// trying again can't help.
  static bool _isGone(Object? error) =>
      error is MoneyFailure &&
      (error.kind == MoneyFailureKind.notFound ||
          error.kind == MoneyFailureKind.notMember);
}
