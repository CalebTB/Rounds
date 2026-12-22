import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/timing.dart';
import 'group_summary.dart';
import 'groups_providers.dart';
import 'groups_repository.dart';
import 'saved_groups_store.dart';

/// The signed-in person's groups, oldest joined first, for the group
/// selector (Sprint 16). Empty while nobody is signed in.
///
/// Read again whenever the setup gate's groups change: a group started,
/// joined, left or removed from, here or, heard live, on another phone
/// (`GroupLeftCheck`). Each list that lands is saved on the phone; when
/// the server can't be reached the saved list is served instead, and it
/// reads again once the phone is online.
class MyGroups extends AsyncNotifier<List<GroupSummary>> {
  @override
  Future<List<GroupSummary>> build() async {
    final person = ref.watch(currentPersonProvider);
    if (person == null) return const [];
    // Read again when the gate's groups change.
    ref.watch(
      setupGateProvider.select((status) => status.value?.groupIds.join(',')),
    );
    final saved = ref.watch(savedGroupsStoreProvider);
    try {
      final groups = await ref
          .watch(groupsRepositoryProvider)
          .myGroups()
          .timeout(LoadingTiming.giveUpAfter);
      unawaited(_save(saved, person.id, groups));
      return groups;
    } catch (error, stack) {
      final kept = await _savedOf(saved, person.id);
      if (kept == null || !ref.mounted) {
        Error.throwWithStackTrace(error, stack);
      }
      _readAgainOnline();
      return kept;
    }
  }

  /// Mutes or unmutes [groupId]'s pushes. The switch moves at once and
  /// moves back if the server refuses or can't be reached, which throws;
  /// after it lands the list is read again.
  Future<void> setMuted(String groupId, bool muted) => _change(
    groupId,
    (group) => group.withMuted(muted),
    (repository) => repository.setMuted(groupId, muted),
  );

  /// Turns nudges down for [groupId], or back on (nudges-1), as [setMuted]
  /// does.
  Future<void> setNudgesOff(String groupId, bool off) => _change(
    groupId,
    (group) => group.withNudgesOff(off),
    (repository) => repository.setNudgesOff(groupId, off),
  );

  Future<void> _change(
    String groupId,
    GroupSummary Function(GroupSummary group) changed,
    Future<void> Function(GroupsRepository repository) send,
  ) async {
    final before = state.value;
    if (before != null) {
      state = AsyncData([
        for (final group in before)
          group.groupId == groupId ? changed(group) : group,
      ]);
    }
    try {
      await send(
        ref.read(groupsRepositoryProvider),
      ).timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      if (ref.mounted && before != null) state = AsyncData(before);
      rethrow;
    }
    if (ref.mounted) ref.invalidateSelf();
  }

  static Future<void> _save(
    SavedGroupsStore store,
    String personId,
    List<GroupSummary> groups,
  ) async {
    try {
      await store.write(personId, groups);
    } catch (_) {
      // The next list that lands tries again.
    }
  }

  static Future<List<GroupSummary>?> _savedOf(
    SavedGroupsStore store,
    String personId,
  ) async {
    try {
      return await store.read(personId).timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      return null;
    }
  }

  void _readAgainOnline() {
    ref.listen(isOnlineProvider, (previous, next) {
      if (next.value == true && previous?.value != true) ref.invalidateSelf();
    });
  }
}

final myGroupsProvider =
    AsyncNotifierProvider.autoDispose<MyGroups, List<GroupSummary>>(
      MyGroups.new,
      retry: noAutomaticRetry,
    );
