import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_crew.dart';
import '../money/money_providers.dart';
import '../money/money_scope.dart';
import 'money_skeleton.dart';
import 'money_view.dart';

/// The Money tab's body for one [scope] (MvpMoney, MvpMoneyEmpty; a
/// one-off's, V2OneOffMoney, Sprint 17): the empty state with Add an
/// expense until a cost lands, then the costs and balances (`MoneyView`),
/// crossfading between them. Faces take their colours from the scope's
/// people (`moneyCrewOf`), so it waits for both reads before it shows.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// the error state with Try again (`LoadView`). Pull down to refresh.
class MoneyBody extends ConsumerWidget {
  const MoneyBody({
    super.key,
    required this.scope,
    required this.tabRoot,
    required this.onAddExpense,
    this.emptyMessage,
  });

  /// The group, or the one-off, whose money shows.
  final MoneyScope scope;

  /// The tab it shows in: a cost or a balance opens inside it.
  final String tabRoot;
  final VoidCallback onAddExpense;

  /// The empty state's words in place of the Money tab's, as a one-off's
  /// "Paid for something for this event?" (V2OneOffMoney).
  final String? emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final overview = ref.watch(moneyOverviewProvider);
    final crew = ref.watch(moneyCrewOf(scope)!);
    final me = ref.watch(currentPersonProvider)?.id;
    final online = ref.watch(isOnlineProvider).value ?? true;
    final scroll = ref.watch(tabScrollProvider(tabRoot));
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
        ?refreshMoneyCrew(ref, scope),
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
                    message:
                        emptyMessage ??
                        strings.moneyTabEmptyMessage(AppConfig.appName),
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
                  tabRoot: tabRoot,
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
        if (!crew.hasValue) retryMoneyCrew(ref, scope);
      },
    );
  }
}
