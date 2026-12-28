import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_limits_providers.dart';
import 'plus_buy_open.dart';

/// Whether Group settings shows what only a Rounds+ group has, by the
/// group's id: the same answer as `groupHasPlusProvider`, read the same
/// way, but for a yes that arrives while that group's Buy screen is up.
/// That one is held as a no until the Buy screen has closed and
/// `durationBase` has passed, so On pops in and the rows open where the
/// person can see them (Motion 68), not behind the thank-you.
///
/// It goes from a no to a yes at that moment, on that phone. On everyone
/// else's it is `groupHasPlusProvider`'s answer as it comes.
final groupShowsPlusProvider = Provider.family<AsyncValue<bool>, String>((
  ref,
  groupId,
) {
  final hasPlus = ref.watch(groupHasPlusProvider(groupId));
  final buy = ref.watch(plusBuyOpenProvider);
  final held =
      buy != null &&
      buy.groupId == groupId &&
      !buy.hadPlus &&
      (hasPlus.value ?? false);
  return held ? const AsyncData(false) : hasPlus;
});
