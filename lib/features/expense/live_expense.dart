import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../money/money_providers.dart';

/// Hears costs and shares change live while something watches it
/// (`WhileShown`), by the cost's id: each change reads the cost again
/// (`expenseProvider`), quietly, keeping what shows while it does, so a
/// share marked paid turns to Paid, and a cost deleted says so, without a
/// pull down.
///
/// Let go, it stops listening. With no connection it is quiet.
final liveExpenseProvider = Provider.autoDispose.family<void, String>((
  ref,
  expenseId,
) {
  final changes = ref
      .watch(moneyRepositoryProvider)
      .changes()
      .listen((_) => ref.invalidate(expenseProvider(expenseId)));
  ref.onDispose(changes.cancel);
});
