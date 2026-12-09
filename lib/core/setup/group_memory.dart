import '../../features/groups/group_summary.dart';
import '../../features/groups/last_group_store.dart';
import '../../features/groups/saved_groups_store.dart';
import '../../features/home/saved/saved_plans_store.dart';
import '../theme/timing.dart';
import 'saved_setup.dart';
import 'setup_status.dart';

/// What the phone keeps about a person's groups for the setup gate: the
/// group last selected, and each group's saved Home plans. Every call lets
/// a store that can't say go, as the next look-up tries again.
class GroupMemory {
  const GroupMemory({
    required this.plans,
    required this.groups,
    required this.lastGroup,
  });

  final SavedPlansStore plans;
  final SavedGroupsStore groups;
  final LastGroupStore lastGroup;

  /// Where the person stands from what was kept, for opening offline.
  SavedSetup get saved =>
      SavedSetup(plans: plans, groups: groups, lastGroup: lastGroup);

  /// [personId]'s last selected group, or null when there is none or it
  /// can't be read in the loading wait.
  static Future<String?> lastOf(LastGroupStore store, String personId) async {
    try {
      return await store.read(personId).timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      return null;
    }
  }

  /// Keeps [groupId] as the group the app opens on next time.
  Future<void> select(String personId, String groupId) =>
      _letGo(() => lastGroup.write(personId, groupId));

  /// Keeps the one-off with [eventId] as the place the app opens on next
  /// time, or, with null, forgets it: the selected group is it again.
  Future<void> selectOneOff(String personId, String? eventId) => _letGo(
    () => eventId == null
        ? lastGroup.clearOneOff(personId)
        : lastGroup.writeOneOff(personId, eventId),
  );

  /// [personId]'s last one-off, or null when their last pick was a group,
  /// or it can't be read in the loading wait.
  static Future<String?> lastOneOffOf(
    LastGroupStore store,
    String personId,
  ) async {
    try {
      return await store
          .readOneOff(personId)
          .timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      return null;
    }
  }

  /// Forgets [groupId]'s saved plans, so a group left or removed from
  /// never opens again offline.
  Future<void> forget(String personId, String groupId) =>
      _letGo(() => plans.clear(personId, groupId: groupId));

  /// After a look-up lands: keeps its selected group for next time, when
  /// it isn't [last], the one kept before, and forgets the saved plans of
  /// each group the phone knew of that isn't one of [status]'s.
  ///
  /// The selected group is written first, before anything is awaited, so a
  /// group selected after the look-up is always the one written last.
  Future<void> found(SetupStatus status, String? last) async {
    final selected = status.groupId;
    final selecting = selected != null && selected != last
        ? select(status.personId, selected)
        : Future<void>.value();
    await forgetAllBut(status.personId, status.groupIds, last: last);
    await selecting;
  }

  /// Forgets the saved plans of every group the phone knows of, from the
  /// saved groups list and [last], that isn't one of [groupIds], the groups
  /// the person is in now.
  Future<void> forgetAllBut(
    String personId,
    List<String> groupIds, {
    required String? last,
  }) async {
    final saved = await _orNull(() => groups.read(personId));
    final known = <String>{
      for (final group in saved ?? const <GroupSummary>[]) group.groupId,
      ?last,
    };
    for (final id in known) {
      if (!groupIds.contains(id)) await forget(personId, id);
    }
  }

  static Future<T?> _orNull<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  static Future<void> _letGo(Future<void> Function() change) async {
    try {
      await change();
    } catch (_) {
      // Let go.
    }
  }
}
