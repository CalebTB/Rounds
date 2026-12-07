import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import 'balance.dart';
import 'expense.dart';
import 'money_repository.dart';
import 'pay_links.dart';
import 'supabase_money_repository.dart';

/// Costs, shares and pay links on the server (Sprint 10).
final moneyRepositoryProvider = Provider<MoneyRepository>(
  (ref) => SupabaseMoneyRepository(Supabase.instance.client),
);

/// The selected group's id for a money call (`currentGroupIdProvider`),
/// read with [ref.watch] so a switch reads again. Throws notMember while
/// the signed-in person is in no group.
String moneyGroupId(Ref ref) =>
    ref.watch(currentGroupIdProvider) ??
    (throw const MoneyFailure(MoneyFailureKind.notMember));

/// The selected group's id at this moment, for a write: a Mark as paid or
/// a nudge goes to the group showing when it was tapped. Throws notMember
/// while the signed-in person is in no group.
String moneyGroupIdNow(Ref ref) =>
    ref.read(currentGroupIdProvider) ??
    (throw const MoneyFailure(MoneyFailureKind.notMember));

/// The Money tab and Home's Balances, and a member's balance with you
/// (`MoneyOverview.balanceWith`), in the selected group. Read again by
/// invalidating it: after a cost is added, changed or deleted, a share is
/// marked paid or put back, or a change is heard; and when another group
/// is selected.
final moneyOverviewProvider = FutureProvider.autoDispose<MoneyOverview>(
  (ref) => ref.watch(moneyRepositoryProvider).overview(moneyGroupId(ref)),
  retry: noAutomaticRetry,
);

/// The unpaid shares between the signed-in person and one other, by their
/// id, in the selected group: Settle up and Owed to you.
final balanceItemsProvider = FutureProvider.autoDispose
    .family<List<BalanceItem>, String>(
      (ref, personId) => ref
          .watch(moneyRepositoryProvider)
          .balanceItems(personId, moneyGroupId(ref)),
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
/// up, a member's profile).
final payLinksProvider = FutureProvider.autoDispose.family<PayLinks, String>(
  (ref, personId) => ref.watch(moneyRepositoryProvider).payLinks(personId),
  retry: noAutomaticRetry,
);
