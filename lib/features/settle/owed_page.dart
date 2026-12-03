import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/expense_back.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_nudge_controller.dart';
import '../money/money_repository.dart';
import 'balance_header.dart';
import 'balance_items_card.dart';
import 'balance_view.dart';
import 'mark_paid_controller.dart';

/// Owed to you in one scroll (MvpOwed, MvpOwedNudged): "Sam owes you $12",
/// the shares they owe you `space-4` under it, each opening its cost's
/// Expense screen where the tab has one, then the wide Nudge and Mark as
/// paid `space-2` apart, `space-4` under them, and the line under those.
///
/// Nudge sends one reminder (`moneyNudgesProvider`), and "Nudge sent to
/// Sam" shows in a toast; after it, or when the last nudge went within a
/// day (`Balance.nudgedAt`), it reads "Nudged today", quiet and disabled.
/// A nudge that didn't get through says so with Retry. Offline, Nudge and
/// Mark as paid are off.
class OwedPage extends ConsumerWidget {
  const OwedPage({
    super.key,
    required this.view,
    required this.paid,
    required this.onMark,
  });

  final BalanceView view;
  final MarkPaidState paid;
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final nudges = ref.watch(moneyNudgesProvider);
    final now = ref.watch(clockProvider).now().toUtc();
    final last = view.nudgedAt;
    final nudged =
        nudges.sent.contains(view.personId) ||
        (last != null && now.difference(last) < NudgeTiming.onceIn);
    final sending = nudges.sending.contains(view.personId);
    final tab = view.tab;

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BalanceHeader(
                personId: view.personId,
                name: view.name,
                color: view.color,
                line: strings.owedOwesYou(view.name),
                cents: view.cents,
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: BalanceItemsCard(
                  items: view.items,
                  onOpen: tab.opensExpenses
                      ? (item) => unawaited(
                          context.push(
                            AppRoutes.expenseOn(
                              tab.root,
                              item.expenseId,
                              back: ExpenseBack.owed,
                            ),
                          ),
                        )
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space2,
                  children: [
                    if (nudged)
                      AppButton(
                        label: strings.owedNudgedToday,
                        icon: AppIcons.check,
                        onPressed: null,
                      )
                    else
                      AppButton(
                        label: strings.owedNudge(view.name),
                        loadingLabel: strings.owedNudging(view.name),
                        loading: sending,
                        icon: AppIcons.bell,
                        onPressed: view.online
                            ? () => unawaited(_nudge(context, ref))
                            : null,
                      ),
                    AppButton(
                      label: strings.settleMarkPaid,
                      loadingLabel: strings.settleMarkingPaid,
                      loading: paid.marking && paid.slow,
                      tone: AppButtonTone.secondary,
                      onPressed: view.online ? onMark : null,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space4,
                  AppSpacing.space2,
                  AppSpacing.space4,
                  0,
                ),
                child: Text(
                  strings.owedCaption(view.name),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.caption.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _nudge(BuildContext context, WidgetRef ref) async {
    final strings = AppLocalizations.of(context);
    final toasts = ToastHost.maybeOf(context);
    final controller = ref.read(moneyNudgesProvider.notifier);
    final problem = await controller.send(view.personId);
    if (problem == null) {
      toasts?.show(AppToastMessage.confirm(strings.owedNudgeSent(view.name)));
    } else if (problem != MoneyFailureKind.nudgeTooSoon) {
      toasts?.show(
        AppToastMessage.problem(
          strings.nudgeFailed(view.name),
          onRetry: () {
            toasts.hide();
            if (context.mounted) unawaited(_nudge(context, ref));
          },
        ),
      );
    }
  }
}
