import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/config/group_limits_providers.dart';
import '../../../core/state/no_retry.dart';
import '../pass/paid_group.dart';
import '../pass/pass_providers.dart';

/// The groups the signed-in person pays for whose Rounds+ still renews, the
/// first bought first (`PassRepository.paidGroups`). Its `value` is null
/// while it loads or when it couldn't be read, and stays what it was while
/// it is read again. Read afresh each time something starts to watch it.
final paidGroupsProvider = FutureProvider.autoDispose<List<PaidGroup>>((
  ref,
) async {
  final personId = ref.watch(
    currentPersonProvider.select((person) => person?.id),
  );
  if (personId == null) return const [];
  return ref.watch(passRepositoryProvider).paidGroups();
}, retry: noAutomaticRetry);

/// Keeps [paidGroupsProvider] current while something watches it
/// (`WhileShown`), as `liveGroupPassProvider` does one group's pass: it is
/// read again when Rounds comes back to the front, as from Apple's
/// subscriptions, and each time a pass changes live.
final livePaidGroupsProvider = Provider.autoDispose<void>((ref) {
  // Held while this is, so a read it starts has somewhere to land.
  ref.listen(paidGroupsProvider, (_, _) {});

  void readAgain() {
    if (ref.mounted) ref.invalidate(paidGroupsProvider);
  }

  // After this build: nothing may be changed while the tree builds. Not
  // when this is the very first read, which has only just been asked for.
  scheduleMicrotask(() {
    if (ref.mounted && !ref.read(paidGroupsProvider).isLoading) readAgain();
  });
  final changes = ref
      .watch(groupLimitsRepositoryProvider)
      .passChanges()
      .listen((_) => readAgain());
  ref.onDispose(changes.cancel);
});
