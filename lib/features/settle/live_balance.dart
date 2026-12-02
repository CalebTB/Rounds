import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../money/money_providers.dart';

/// Hears money changes live while something watches it (`WhileShown`),
/// by the other person's id: each change reads the shares between the two
/// again (`balanceItemsProvider`) and the overview the names and nudges
/// come from, quietly, keeping what shows while it does. So a share the
/// other side marks paid leaves Settle up and Owed to you without a pull
/// down.
///
/// Let go, it stops listening. `MoneyRepository.changes` never fails.
final liveBalanceProvider = Provider.autoDispose.family<void, String>((
  ref,
  personId,
) {
  final changes = ref.watch(moneyRepositoryProvider).changes().listen((_) {
    ref.invalidate(balanceItemsProvider(personId));
    ref.invalidate(moneyOverviewProvider);
  });
  ref.onDispose(changes.cancel);
});
