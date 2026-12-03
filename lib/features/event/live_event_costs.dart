import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../money/money_providers.dart';

/// Hears one event's costs live, by the event's id, while something
/// watches it (`WhileShown`): each change to a cost or a share reads the
/// event's costs again (`eventCostsProvider`), quietly, keeping what shows
/// while it does, so the Costs card and a past event's costs follow a new
/// cost, a change or a payment without a pull down (Sprint 10).
///
/// Let go, it stops listening. With no connection it is quiet, and the
/// costs still read when the page opens, comes back from a cost, or is
/// pulled down.
final liveEventCostsProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final changes = ref
      .watch(moneyRepositoryProvider)
      .changes()
      .listen((_) => ref.invalidate(eventCostsProvider(eventId)));
  ref.onDispose(changes.cancel);
});
