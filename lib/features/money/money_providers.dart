import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import 'balance.dart';
import 'expense.dart';
import 'money_repository.dart';
import 'money_scope.dart';
import 'pay_links.dart';
import 'supabase_money_repository.dart';

/// Costs, shares and pay links on the server (Sprint 10).
final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => SupabaseMoneyRepository(Supabase.instance.client),
);

/// Where money is counted now: inside a one-off, its event alone (Sprint
/// 17); otherwise the selected group. Null in neither.
final moneyScopeProvider = Provider<MoneyScope?>((ref) {
  final oneOff = ref.watch(currentOneOffIdProvider);
  if (oneOff != null) return MoneyScope.event(oneOff);
  final groupId = ref.watch(currentGroupIdProvider);
  return groupId == null ? null : MoneyScope.group(groupId);
});

/// The scope for a money call (`moneyScopeProvider`), read with
/// [ref.watch] so a switch reads again. Throws notMember while the
/// signed-in person is in no group and no one-off.
MoneyScope moneyScope(Ref ref) =>
    ref.watch(moneyScopeProvider) ??
    (throw const MoneyFailure(MoneyFailureKind.notMember));

/// The scope at this moment, for a write: a Mark as paid or a nudge goes
/// to the group or one-off showing when it was tapped. Throws notMember
/// in neither.
MoneyScope moneyScopeNow(Ref ref) =>
    ref.read(moneyScopeProvider) ??
    (throw const MoneyFailure(MoneyFailureKind.notMember));

/// The Money tab and Home's Balances, and a member's balance with you
/// (`MoneyOverview.balanceWith`), in the selected group, or inside a
/// one-off, its event alone. Read again by
/// invalidating it: after a cost is added, changed or deleted, a share is
/// marked paid or put back, or a change is heard; and when another group
/// is selected.
final moneyOverviewProvider = FutureProvider.autoDispose<MoneyOverview>(
  (ref) => ref.watch(moneyRepositoryProvider).overview(moneyScope(ref)),
  retry: noAutomaticRetry,
);

/// The unpaid shares between the signed-in person and one other, by their
/// id, in the selected group: Settle up and Owed to you.
final balanceItemsProvider = FutureProvider.autoDispose
    .family<List<BalanceItem>, String>(
      (ref, personId) => ref
          .watch(moneyRepositoryProvider)
          .balanceItems(personId, moneyScope(ref)),
      retry: noAutomaticRetry,
    );

/// One cost, by its id: the Expense screen.
final expenseProvider = FutureProvider.autoDispose.family<Expense, String>(
  (ref, expenseId) => ref.watch(moneyRepositoryProvider).expense(expenseId),
  retry: noAutomaticRetry,
);

/// Every cost on one event, by the event's id: the event page's Costs card.
final eventCostsProvider = FutureProvider.autoDispose
    .family<List<Expense>, String>(
      (ref, eventId) => ref.watch(moneyRepositoryProvider).eventCosts(eventId),
      retry: noAutomaticRetry,
    );

/// One person's pay links, by their id: the signed-in person's own (Add
/// expense asks for them when there are none) or a group-mate's (Settle
/// up, a member's profile). Inside a one-off, someone else's are read
/// through the people on it (Sprint 17).
final payLinksProvider = FutureProvider.autoDispose.family<PayLinks, String>((
  ref,
  personId,
) {
  final oneOff = ref.watch(currentOneOffIdProvider);
  final me = ref.watch(currentPersonProvider)?.id;
  return ref
      .watch(moneyRepositoryProvider)
      .payLinks(personId, eventId: personId == me ? null : oneOff);
}, retry: noAutomaticRetry);
