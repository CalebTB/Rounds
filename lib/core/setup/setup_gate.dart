import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/crew/crew_providers.dart';
import '../../features/crew/crew_repository.dart';
import '../../features/profile/profile_providers.dart';
import '../../features/profile/profile_repository.dart';
import '../auth/auth_providers.dart';
import '../state/no_retry.dart';
import '../theme/theme.dart';
import 'first_arrival.dart';
import 'setup_stage.dart';
import 'setup_status.dart';

/// Finds out where the signed-in person stands, once each time someone
/// signs in, and hears when that changes: Your profile saved, a group
/// started or joined. The router reads the stage from it.
///
/// Null while nobody is signed in.
class SetupGate extends AsyncNotifier<SetupStatus?> {
  @override
  Future<SetupStatus?> build() {
    final person = ref.watch(currentPersonProvider);
    if (person == null) return Future.value();
    return _lookUp(
      person.id,
      ref.watch(profileRepositoryProvider),
      ref.watch(crewRepositoryProvider),
    ).timeout(LoadingTiming.giveUpAfter);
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
    ref.read(firstArrivalProvider).arm();
  }

  /// Out of the group, having left it or been removed from it: Join or
  /// start a group is next, and Home, Crew and Invite stop reading it.
  void groupLeft() => _update((status) => status.withoutGroup());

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
