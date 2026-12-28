import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/auth/auth_providers.dart';
import '../../../core/clock/clock_provider.dart';
import '../../../core/config/group_limits_controller.dart' show GroupOfPerson;
import '../../../core/config/group_limits_providers.dart';
import '../../../core/state/no_retry.dart';
import 'group_pass.dart';
import 'group_pass_controller.dart';
import 'pass_repository.dart';
import 'supabase_pass_repository.dart';

final passRepositoryProvider = Provider<PassRepository>(
  (ref) => SupabasePassRepository(
    Supabase.instance.client,
    clock: ref.watch(clockProvider),
    personId: () => ref.read(currentPersonProvider)?.id,
  ),
);

/// One group's Rounds+ pass, by the group's id: who bought it, since when,
/// until when, and whether it renews. Its `value` is null while it loads,
/// when it couldn't be read, or with nobody signed in.
///
/// Whether the group has Rounds+ is `groupHasPlusProvider`'s to say: that
/// one knows before the server answers.
///
/// It is read once and kept, so a page shows it at once the next time. A
/// screen that uses it puts [liveGroupPassProvider] in a `WhileShown`,
/// which reads it again as the group's limits are. For one answer that has
/// to be the latest, as a sheet that asks first needs, call
/// `PassRepository.pass`.
final groupPassProvider = Provider.family<AsyncValue<GroupPass>, String>((
  ref,
  groupId,
) {
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return const AsyncLoading();
  return ref.watch(groupPassOfProvider((personId: personId, groupId: groupId)));
});

/// Keeps one group's pass and its limits current while something watches
/// it (`WhileShown`), by the group's id. It is `liveGroupLimitsProvider`
/// and the pass with it: both are read again when a screen opens or shows
/// again, when Rounds comes back to the front, and each time a pass changes
/// live. A screen needs only this one of the two.
final liveGroupPassProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  ref.listen(liveGroupLimitsProvider(groupId), (_, _) {});
  final personId = ref.watch(_personIdProvider);
  if (personId == null) return;
  final pass = groupPassOfProvider((personId: personId, groupId: groupId));
  // Held while this is, so a read it starts has somewhere to land.
  ref.listen(pass, (_, _) {});

  void readAgain() {
    if (!ref.mounted) return;
    unawaited(ref.read(pass.notifier).readAgain());
  }

  // After this build: nothing may be changed while the tree builds. Not
  // when this is the very first read, which has only just been asked for.
  scheduleMicrotask(() {
    if (ref.mounted && !ref.read(pass).isLoading) readAgain();
  });
  final changes = ref
      .watch(groupLimitsRepositoryProvider)
      .passChanges()
      .listen((_) => readAgain());
  ref.onDispose(changes.cancel);
});

/// One person's read of one group's pass: what [groupPassProvider] gives
/// for whoever is signed in. Screens read [groupPassProvider]; this is for
/// the providers here and their tests. Let go once nobody reads it, as when
/// that person signs out.
final groupPassOfProvider = AsyncNotifierProvider.autoDispose
    .family<GroupPassController, GroupPass, GroupOfPerson>(
      GroupPassController.new,
      retry: noAutomaticRetry,
    );

final _personIdProvider = Provider<String?>(
  (ref) => ref.watch(currentPersonProvider.select((person) => person?.id)),
);
