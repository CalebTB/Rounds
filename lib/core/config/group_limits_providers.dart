import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_providers.dart';
import '../state/no_retry.dart';
import 'group_has_plus.dart';
import 'group_limits.dart';
import 'group_limits_controller.dart';
import 'group_limits_repository.dart';
import 'group_plus_memory.dart';
import 'prefs_group_plus_memory.dart';
import 'supabase_group_limits_repository.dart';

final groupLimitsRepositoryProvider = Provider<GroupLimitsRepository>(
  (ref) => SupabaseGroupLimitsRepository(Supabase.instance.client),
);

/// Whether each group had Rounds+ when the phone last asked, kept on the
/// phone.
final groupPlusMemoryProvider = Provider<GroupPlusMemory>(
  (ref) => const PrefsGroupPlusMemory(),
);

/// What one group has, by its id (limits-1): whether it has Rounds+, any
/// emoji, the most wishlist links, poll choices and Find a date days, and
/// what its crew chat keeps. The one place a screen asks.
///
/// While it loads, or if it couldn't be read, a screen shows the free
/// look: the limits `app_config` has, and nothing only Rounds+ shows. For
/// whether to show what only a Rounds+ group has, read
/// [groupHasPlusProvider], which knows before the server answers.
///
/// A one-off has no group, and neither does someone in no group: they
/// keep reading `app_config` (`limits_providers.dart`).
///
/// It is read once and kept. A screen that uses it also listens to
/// [liveGroupLimitsProvider] while it shows, which reads it again; a read
/// that failed is tried again only then.
///
/// It is the signed-in person's: when someone else signs in it is read
/// afresh, and what the phone remembered for the person before is
/// forgotten (Decided 18). With nobody signed in it stays unread.
final groupLimitsProvider = Provider.family<AsyncValue<GroupLimits>, String>((
  ref,
  groupId,
) {
  ref.listen(_personIdProvider, (before, now) {
    if (before != null && before != now) unawaited(_forget(ref, before));
  });
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return const AsyncLoading();
  return ref.watch(
    groupLimitsOfProvider((personId: personId, groupId: groupId)),
  );
});

/// Whether to show what only a Rounds+ group has, by the group's id: the
/// seventh spot in the hold menu, the magnifying glass. Read it as
/// `ref.watch(groupHasPlusProvider(id)).value ?? false`: a phone that
/// doesn't know yet shows the free look (Decided 18).
///
/// Its first answer is what the phone remembers from the last time it
/// asked, so it is there at once when Rounds opens, or, on a phone that
/// remembers nothing, the server's. From then on it is the server's
/// latest. So it goes from a no to a yes only when Rounds+ really starts,
/// which is when the glass pops in (Motion 76): a first answer of yes is
/// no start. With nobody signed in it is a no.
final groupHasPlusProvider = Provider.family<AsyncValue<bool>, String>((
  ref,
  groupId,
) {
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return const AsyncData(false);
  // Keeps the limits, and with them the forgetting, alive beside it.
  ref.listen(groupLimitsProvider(groupId), (_, _) {});
  return ref.watch(
    groupHasPlusOfProvider((personId: personId, groupId: groupId)),
  );
});

/// Keeps one group's limits current while something watches it
/// (`WhileShown`), by the group's id: it reads them again when it starts,
/// and each time a pass changes live.
///
/// `WhileShown` lets it go while its screen is covered or the app is in
/// the background and takes it up again after, so the limits are read
/// again when a screen that uses them opens, when it shows again, and when
/// Rounds comes back to the front. That matters because Rounds+ running
/// out by time sends no change.
///
/// Let go, it stops listening. With no connection it is quiet, and the
/// limits stay as they were last read. With nobody signed in it does
/// nothing.
final liveGroupLimitsProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return;
  final limits = groupLimitsOfProvider((personId: personId, groupId: groupId));
  // Held while this is, so a read it starts has somewhere to land.
  ref.listen(limits, (_, _) {});

  void readAgain() {
    if (!ref.mounted) return;
    unawaited(ref.read(limits.notifier).readAgain());
  }

  // After this build: nothing may be changed while the tree builds. Not
  // when this is the very first read, which has only just been asked for.
  scheduleMicrotask(() {
    if (ref.mounted && !ref.read(limits).isLoading) readAgain();
  });
  final changes = ref
      .watch(groupLimitsRepositoryProvider)
      .passChanges()
      .listen((_) => readAgain());
  ref.onDispose(changes.cancel);
});

/// One person's read of one group's limits: what [groupLimitsProvider]
/// gives for whoever is signed in, and where `readAgain` lives. Screens
/// read [groupLimitsProvider]; this is for the providers here and their
/// tests. Let go once nobody reads it, as when that person signs out.
final groupLimitsOfProvider = AsyncNotifierProvider.autoDispose
    .family<GroupLimitsController, GroupLimits, GroupOfPerson>(
      GroupLimitsController.new,
      retry: noAutomaticRetry,
    );

/// One person's answer to whether one group has Rounds+: what
/// [groupHasPlusProvider] gives for whoever is signed in.
final groupHasPlusOfProvider = AsyncNotifierProvider.autoDispose
    .family<GroupHasPlus, bool, GroupOfPerson>(
      GroupHasPlus.new,
      retry: noAutomaticRetry,
    );

final _personIdProvider = Provider<String?>(
  (ref) => ref.watch(currentPersonProvider.select((person) => person?.id)),
);

/// Best effort: what stays is dropped when the next person's first answer
/// is kept (`GroupPlusMemory.remember`), and nobody reads another's.
Future<void> _forget(Ref ref, String personId) async {
  try {
    await ref.read(groupPlusMemoryProvider).forget(personId);
  } on Exception {
    return;
  }
}
