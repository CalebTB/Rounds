import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/crew/crew_providers.dart';
import '../../features/crew/crew_repository.dart';
import '../../features/home/saved/saved_plans_providers.dart';
import '../../features/home/saved/saved_plans_store.dart';
import '../../features/profile/profile_providers.dart';
import '../../features/profile/profile_repository.dart';
import '../auth/auth_providers.dart';
import '../connectivity/connectivity_providers.dart';
import '../state/no_retry.dart';
import '../theme/theme.dart';
import 'first_arrival.dart';
import 'setup_stage.dart';
import 'setup_status.dart';

/// Finds out where the signed-in person stands, once each time someone
/// signs in, and hears when that changes: Your profile saved, a group
/// started or joined. The router reads the stage from it.
///
/// When the look-up fails, as it does with no connection, and Home's plans
/// are saved on the phone for this person, the person is let in with the
/// saved plans' group, and the gate looks again as soon as the phone is
/// online (Sprint 15). A look-up that lands always wins over the saved one.
///
/// Null while nobody is signed in.
class SetupGate extends AsyncNotifier<SetupStatus?> {
  @override
  Future<SetupStatus?> build() async {
    final person = ref.watch(currentPersonProvider);
    if (person == null) return null;
    final saved = ref.watch(savedPlansStoreProvider);
    try {
      final found = await _lookUp(
        person.id,
        ref.watch(profileRepositoryProvider),
        ref.watch(crewRepositoryProvider),
      ).timeout(LoadingTiming.giveUpAfter);
      unawaited(_forgetSavedUnless(saved, person.id, found.groupId));
      return found;
    } catch (error, stack) {
      final groupId = await _savedGroupOf(saved, person.id);
      if (groupId == null || !ref.mounted) {
        Error.throwWithStackTrace(error, stack);
      }
      _lookAgainOnline();
      return SetupStatus(
        personId: person.id,
        hasProfile: true,
        groupId: groupId,
      );
    }
  }

  /// The group of [personId]'s saved plans, or null when there are none or
  /// they can't be read in the loading wait.
  static Future<String?> _savedGroupOf(
    SavedPlansStore store,
    String personId,
  ) async {
    try {
      final plans = await store
          .read(personId)
          .timeout(LoadingTiming.giveUpAfter);
      return plans?.groupId;
    } catch (_) {
      return null;
    }
  }

  /// Drops [personId]'s saved plans unless they are of [groupId], the
  /// group the person is in now, so a group they left or were removed
  /// from never lets them in again offline. A store that can't say is let
  /// go: the next look-up tries again.
  static Future<void> _forgetSavedUnless(
    SavedPlansStore store,
    String personId,
    String? groupId,
  ) async {
    try {
      final plans = await store.read(personId);
      if (plans != null && plans.groupId != groupId) {
        await store.clear(personId);
      }
    } catch (_) {
      // Let go.
    }
  }

  /// Let in on the saved group: looks up again when the phone next says
  /// it is online, keeping the saved status on screen meanwhile.
  void _lookAgainOnline() {
    ref.listen(isOnlineProvider, (previous, next) {
      if (next.value == true && previous?.value != true) ref.invalidateSelf();
    });
  }

  static Future<SetupStatus> _lookUp(
    String personId,
    ProfileRepository profiles,
    CrewRepository crew,
  ) async {
    if (!await profiles.hasProfile(personId)) {
      return SetupStatus(personId: personId, hasProfile: false);
    }
    return SetupStatus(
      personId: personId,
      hasProfile: true,
      groupId: await crew.myGroupId(personId),
    );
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

  /// A group was started or joined: the tabs are next, and the first Home
  /// plays Motion 23.
  void groupEntered(String groupId) {
    _update((status) => status.withGroup(groupId));
    _forgetSavedOf(groupId);
    ref.read(firstArrivalProvider).arm();
  }

  /// Out of the group, having left it or been removed from it: Join or
  /// start a group is next, and Home, Crew and Invite stop reading it.
  /// Their saved plans go too, so the group can't open again offline.
  void groupLeft() {
    _update((status) => status.withoutGroup());
    _forgetSavedOf(null);
  }

  /// Drops the signed-in person's saved plans unless they are of
  /// [groupId].
  void _forgetSavedOf(String? groupId) {
    final person = ref.read(currentPersonProvider);
    if (person == null) return;
    unawaited(
      _forgetSavedUnless(ref.read(savedPlansStoreProvider), person.id, groupId),
    );
  }

  void _update(SetupStatus Function(SetupStatus status) change) {
    final person = ref.read(currentPersonProvider);
    if (person == null) return;
    final known = state.value;
    final current = known != null && known.personId == person.id
        ? known
        : SetupStatus(personId: person.id, hasProfile: false);
    state = AsyncData(change(current));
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

/// The signed-in person's group id, or null until they are in one. Home,
/// Crew and Invite to group read their group through this.
final currentGroupIdProvider = Provider<String?>((ref) {
  final person = ref.watch(currentPersonProvider);
  final known = ref.watch(setupGateProvider).value;
  if (person == null || known == null || known.personId != person.id) {
    return null;
  }
  return known.groupId;
});
