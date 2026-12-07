import '../../features/groups/group_summary.dart';
import '../../features/groups/last_group_store.dart';
import '../../features/groups/saved_groups_store.dart';
import '../../features/home/saved/saved_plans_store.dart';
import '../theme/timing.dart';
import 'setup_status.dart';

/// What the phone kept of where a person stands, for letting them in when
/// the setup gate's look-up fails, as it does with no connection (Sprint
/// 15, per group since Sprint 16).
///
/// Their groups are the last list the group selector saved, or only the
/// last selected group when there is none. The selected group is the last
/// one selected, when its Home plans are saved, or else the first of their
/// groups whose plans are. With no group's plans saved there is nothing to
/// let them in on.
class SavedSetup {
  const SavedSetup({
    required this.plans,
    required this.groups,
    required this.lastGroup,
  });

  final SavedPlansStore plans;
  final SavedGroupsStore groups;
  final LastGroupStore lastGroup;

  /// [personId]'s status from what was kept, or null when nothing was, or
  /// it can't be read in the loading wait.
  Future<SetupStatus?> statusOf(String personId) async {
    final last = await _orNull(() => lastGroup.read(personId));
    final saved = await _orNull(() => groups.read(personId));
    final ids = <String>[
      for (final group in saved ?? const <GroupSummary>[]) group.groupId,
      if (saved == null && last != null) last,
    ];
    final candidates = [
      if (last != null && ids.contains(last)) last,
      for (final id in ids)
        if (id != last) id,
    ];
    for (final id in candidates) {
      final kept = await _orNull(() => plans.read(personId, id));
      if (kept != null) {
        return SetupStatus(
          personId: personId,
          hasProfile: true,
          groupIds: ids,
          groupId: id,
        );
      }
    }
    return null;
  }

  static Future<T?> _orNull<T>(Future<T?> Function() read) async {
    try {
      return await read().timeout(LoadingTiming.giveUpAfter);
    } catch (_) {
      return null;
    }
  }
}
