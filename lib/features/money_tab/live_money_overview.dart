import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../money/money_providers.dart';

/// Hears costs and shares change live while something watches it
/// (`WhileShown`): each change reads the Money tab again
/// (`moneyOverviewProvider`), quietly, keeping what shows while it does, so
/// a cost a friend adds, or a share they mark paid, shows without a pull
/// down.
///
/// Let go, it stops listening. With no connection it is quiet, and the tab
/// still refreshes when pulled down.
final liveMoneyOverviewProvider = Provider.autoDispose<void>((ref) {
  final changes = ref
      .watch(moneyRepositoryProvider)
      .changes()
      .listen((_) => ref.invalidate(moneyOverviewProvider));
  ref.onDispose(changes.cancel);
});
