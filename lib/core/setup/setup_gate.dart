import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/crew/crew_providers.dart';
import '../../features/crew/crew_repository.dart';
import '../../features/groups/groups_providers.dart';
import '../../features/groups/last_group_store.dart';
import '../../features/home/saved/saved_plans_providers.dart';
import '../../features/one_offs/one_offs_providers.dart';
import '../../features/one_offs/one_off.dart';
import '../../features/profile/profile_providers.dart';
import '../../features/profile/profile_repository.dart';
import '../../features/tour/memory/tour_due.dart';
import '../../features/tour/tour_providers.dart';
import '../auth/auth_providers.dart';
import '../connectivity/connectivity_providers.dart';
import '../state/no_retry.dart';
import '../theme/theme.dart';
import 'first_arrival.dart';
import 'group_memory.dart';
import 'setup_stage.dart';
import 'setup_status.dart';

/// Finds out where the signed-in person stands, once each time someone
/// signs in, and hears when that changes: Your profile saved, a group
/// started, joined, selected or left. The router reads the stage from it.
///
/// A person can be in several groups (Sprint 16). The look-up selects the
/// group they last had selected (`LastGroupStore`) while they are still in
/// it, or else the first they joined. Every tab shows the selected group.
///
/// When their last pick was a one-off (Sprint 17) that is still theirs,
/// the app opens inside it; someone in no group with a one-off opens in
/// their first. A one-off look-up that fails is passed over: the app
/// opens in the group.
///
/// When the look-up fails, as it does with no connection, and Home's plans
/// are saved on the phone for one of this person's groups, the person is
/// let in on what the phone kept (`SavedSetup`), and the gate looks again
/// as soon as the phone is online (Sprint 15). A look-up that lands always
/// wins over the saved one.
///
/// Null while nobody is signed in.
class SetupGate extends AsyncNotifier<SetupStatus?> {
  @override
  Future<SetupStatus?> build() async {
    final person = ref.watch(currentPersonProvider);
    if (person == null) return null;
    final memory = _memory();
    try {
      final (found, last, lastOneOff) = await _lookUp(
        person.id,
        ref.watch(profileRepositoryProvider),
        ref.watch(crewRepositoryProvider),
        // Read only when asked, inside its own catch.
        () => ref.read(oneOffsRepositoryProvider).myOneOffs(),
        memory.lastGroup,
      ).timeout(LoadingTiming.giveUpAfter);
      unawaited(memory.found(found, last));
      if (found.oneOffId != lastOneOff) {
        unawaited(memory.selectOneOff(person.id, found.oneOffId));
      }
      return found;
    } catch (error, stack) {
      final kept = await memory.saved.statusOf(person.id);
      if (kept == null || !ref.mounted) {
        Error.throwWithStackTrace(error, stack);
      }
      _lookAgainOnline();
      return kept;
    }
  }

  GroupMemory _memory() => GroupMemory(
    plans: ref.watch(savedPlansStoreProvider),
    groups: ref.watch(savedGroupsStoreProvider),
    lastGroup: ref.watch(lastGroupStoreProvider),
  );

  /// Let in on the saved group: looks up again when the phone next says
  /// it is online, keeping the saved status on screen meanwhile.
  void _lookAgainOnline() {
    ref.listen(isOnlineProvider, (previous, next) {
      if (next.value == true && previous?.value != true) ref.invalidateSelf();
    });
  }

  /// Where [personId] stands, with the group they last had selected and
  /// the one-off they were last inside.
  ///
  /// With no profile, their first one-off is still looked for: someone
  /// who made their account on the website has the one-off they made and
  /// a profile with no birthday yet (Sprint 18). Once Your profile has
  /// their birthday they land inside it, not on Join or start a group.
  static Future<(SetupStatus, String?, String?)> _lookUp(
    String personId,
    ProfileRepository profiles,
    CrewRepository crew,
    Future<List<OneOff>> Function() oneOffs,
    LastGroupStore lastGroup,
  ) async {
    if (!await profiles.hasProfile(personId)) {
      final status = SetupStatus(personId: personId, hasProfile: false);
      final oneOff = await _oneOffToOpen(oneOffs, null, orFirst: true);
      return (oneOff == null ? status : status.inOneOff(oneOff), null, null);
    }
    final ids = await crew.myGroupIds(personId);
    final last = await GroupMemory.lastOf(lastGroup, personId);
    final lastOneOff = await GroupMemory.lastOneOffOf(lastGroup, personId);
    var status = SetupStatus(personId: personId, hasProfile: true);
    if (ids.isNotEmpty) {
      final selected = last != null && ids.contains(last) ? last : ids.first;
      status = status.withGroups(ids).selecting(selected);
    }
    if (lastOneOff == null && ids.isNotEmpty) {
      return (status, last, lastOneOff);
    }
    final oneOff = await _oneOffToOpen(
      oneOffs,
      lastOneOff,
      orFirst: ids.isEmpty,
    );
    return (
      oneOff == null ? status : status.inOneOff(oneOff),
      last,
      lastOneOff,
    );
  }

  /// The one-off to open in: [lastOneOff] while it is still one of the
  /// person's, or else, [orFirst] (in no group), their first; null with
  /// none, or when they can't be read.
  static Future<String?> _oneOffToOpen(
    Future<List<OneOff>> Function() oneOffs,
    String? lastOneOff, {
    required bool orFirst,
  }) async {
    try {
      final ids = [for (final one in await oneOffs()) one.eventId];
      if (lastOneOff != null && ids.contains(lastOneOff)) return lastOneOff;
      return orFirst ? ids.firstOrNull : null;
    } catch (_) {
      return null;
    }
  }

  /// Looks again, after the look-up failed. Completes when it lands.
  Future<void> retry() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // The state says it failed; the waiting place shows it.
    }
  }

  /// Your profile was saved: Join or start a group is next.
  void profileSaved() => _update((status) => status.withProfile());

  /// A group was started or joined: it is selected, the tabs are next, and
  /// the first Home plays Motion 23.
  ///
  /// A first group on this phone owes the tour's offer (tour-1, Builds 1).
  void groupEntered(String groupId) {
    final before = state.value;
    _update((status) => status.withGroup(groupId));
    ref.read(firstArrivalProvider).arm();
    final person = ref.read(currentPersonProvider);
    if (person == null) return;
    unawaited(
      owesTourOnFirstGroup(
        ref.read(tourMemoryProvider),
        personId: person.id,
        before: before,
      ).catchError((Object _) {}),
    );
  }

  /// [groupId] selected, from the group selector or a push about it: every
  /// tab goes back to its root for it (`AppShell`), and the app opens on it
  /// next time.
  void groupSelected(String groupId) =>
      _update((status) => status.selecting(groupId));

  /// Inside the one-off with event [eventId], from the group selector
  /// (Sprint 17): the one-off's tabs show, and the app opens in it next
  /// time.
  void oneOffSelected(String eventId) =>
      _update((status) => status.inOneOff(eventId));

  /// Out of the one-off with event [eventId], having left it: back in the
  /// selected group, or, with none, Join or start a group is next.
  void oneOffLeft(String eventId) =>
      _update((status) => status.withoutOneOff(eventId));

  /// Out of [groupId], having left it or been removed from it. Its saved
  /// plans go, so it can't open again offline. When it was the selected
  /// group the first that remains is selected; with none left, Join or
  /// start a group is next.
  void groupLeft(String groupId) =>
      _update((status) => status.withoutGroup(groupId));

  /// The groups the server says the person is in now, oldest joined first,
  /// as `GroupLeftCheck` finds them: the selected one stays selected while
  /// it is one of them, or else the first is. Groups no longer among them
  /// are forgotten as [groupLeft] forgets them.
  void groupsFound(List<String> groupIds) =>
      _update((status) => status.withGroups(groupIds));

  void _update(SetupStatus Function(SetupStatus status) change) {
    final person = ref.read(currentPersonProvider);
    if (person == null) return;
    final known = state.value;
    final current = known != null && known.personId == person.id
        ? known
        : SetupStatus(personId: person.id, hasProfile: false);
    final next = change(current);
    state = AsyncData(next);
    unawaited(_remember(current, next));
  }

  /// Keeps the selected group for next time, and forgets the saved plans
  /// of each group the person is no longer in.
  Future<void> _remember(SetupStatus before, SetupStatus after) async {
    final memory = GroupMemory(
      plans: ref.read(savedPlansStoreProvider),
      groups: ref.read(savedGroupsStoreProvider),
      lastGroup: ref.read(lastGroupStoreProvider),
    );
    final selected = after.groupId;
    if (selected != null && selected != before.groupId) {
      await memory.select(after.personId, selected);
    }
    if (after.oneOffId != before.oneOffId) {
      await memory.selectOneOff(after.personId, after.oneOffId);
    }
    final known = {...before.groupIds, ?before.groupId};
    for (final gone in known) {
      if (!after.groupIds.contains(gone)) {
        await memory.forget(after.personId, gone);
      }
    }
  }
}

final setupGateProvider = AsyncNotifierProvider<SetupGate, SetupStatus?>(
  SetupGate.new,
  retry: noAutomaticRetry,
);

/// Where the router sends the signed-in person now.
final setupStageProvider = Provider<SetupStage>((ref) {
  final person = ref.watch(currentPersonProvider);
  return setupStageOf(
    personId: person?.id,
    status: ref.watch(setupGateProvider),
  );
});

/// The signed-in person's selected group's id, or null until they are in
/// one. Every tab reads its group through this; it changes when another
/// group is selected (`SetupGate.groupSelected`).
final currentGroupIdProvider = Provider<String?>((ref) {
  final person = ref.watch(currentPersonProvider);
  final known = ref.watch(setupGateProvider).value;
  if (person == null || known == null || known.personId != person.id) {
    return null;
  }
  return known.groupId;
});

/// The one-off the signed-in person is inside (Sprint 17), its event's id,
/// or null while a group is selected. The one-off's tabs read it.
final currentOneOffIdProvider = Provider<String?>((ref) {
  final person = ref.watch(currentPersonProvider);
  final known = ref.watch(setupGateProvider).value;
  if (person == null || known == null || known.personId != person.id) {
    return null;
  }
  return known.oneOffId;
});
