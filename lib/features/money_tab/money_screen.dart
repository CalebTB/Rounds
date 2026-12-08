import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../groups/selector/group_selector.dart';
import '../money/money_providers.dart';
import 'live_money_overview.dart';
import 'money_skeleton.dart';
import 'money_view.dart';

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
/// tab waits for both reads before it shows.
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
              child: _MoneyBody(
                key: ValueKey(groupId),
                groupId: groupId,
                onAddExpense: addExpense,
              ),
            ),
    );
  }
}

class _MoneyBody extends ConsumerWidget {
  const _MoneyBody({
    super.key,
    required this.groupId,
    required this.onAddExpense,
  });

  final String groupId;
  final VoidCallback onAddExpense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final overview = ref.watch(moneyOverviewProvider);
    final crew = ref.watch(crewGroupProvider(groupId));
    final me = ref.watch(currentPersonProvider)?.id;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final scroll = ref.watch(tabScrollProvider(AppRoutes.money));
    final overviewFailed = overview.hasError && !overview.hasValue;
    final crewFailed = crew.hasError && !crew.hasValue;
    final failed = overviewFailed || crewFailed;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return LoadView(
      hasContent: overview.hasValue && crew.hasValue && me != null,
      failed: failed,
      // Once something failed, only its own retry counts as working.
      working: failed
          ? (overviewFailed && overview.isLoading) ||
                (crewFailed && crew.isLoading)
          : overview.isLoading || crew.isLoading,
      onRefresh: () => Future.wait([
        ref.refresh(moneyOverviewProvider.future),
        ref.refresh(crewGroupProvider(groupId).future),
      ]),
      content: (context) {
        final shown = overview.requireValue;
        return KeptSwitcher(
          duration: fade.duration,
          switchInCurve: fade.curve,
          switchOutCurve: fade.curve,
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: shown.noCosts
              ? AppCenteredBody(
                  key: const ValueKey(#noCosts),
                  child: EmptyState(
                    title: strings.moneyTabEmptyTitle,
                    message: strings.moneyTabEmptyMessage(AppConfig.appName),
                    actionLabel: strings.moneyTabEmptyAction,
                    actionIcon: AppIcons.plus,
                    onAction: onAddExpense,
                  ),
                )
              : MoneyView(
                  key: const ValueKey(#costs),
                  overview: shown,
                  crew: crew.requireValue,
                  me: me!,
                  online: online,
                  controller: scroll,
                ),
        );
      },
      loading: (context) => const MoneySkeleton(),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.moneyTabLoadFailedTitle,
              message: strings.moneyTabLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      // Whatever isn't here yet: what failed, or what ran too long.
      onRetry: () {
        if (!overview.hasValue) ref.invalidate(moneyOverviewProvider);
        if (!crew.hasValue) ref.invalidate(crewGroupProvider(groupId));
      },
    );
  }
}
