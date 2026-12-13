import 'package:flutter/foundation.dart';

/// Where a signed-in person stands in getting set up: whether they have a
/// profile, the groups they are in, and the one selected (Sprint 16), or
/// the one-off they are inside (Sprint 17).
@immutable
class SetupStatus {
  const SetupStatus({
    required this.personId,
    required this.hasProfile,
    this.groupIds = const [],
    this.groupId,
    this.oneOffId,
  });

  /// Whose status this is, so a status left over from someone who signed
  /// out is never read as the next person's.
  final String personId;
  final bool hasProfile;

  /// The groups they are an active member of, oldest joined first.
  final List<String> groupIds;

  /// The selected group, one of [groupIds], or null when they are in none.
  /// Every tab shows this group only.
  final String? groupId;

  /// The one-off picked in the group selector (Sprint 17), its event's id,
  /// or null while a group is selected. While it is set the app is inside
  /// the one-off, with its own tabs; [groupId] stays the group the app
  /// goes back to, when there is one.
  final String? oneOffId;

  /// Whether there is somewhere to show the tabs for: a group or a one-off.
  bool get hasPlace => groupId != null || oneOffId != null;

  SetupStatus withProfile() => SetupStatus(
    personId: personId,
    hasProfile: true,
    groupIds: groupIds,
    groupId: groupId,
    oneOffId: oneOffId,
  );

  /// A group started or joined: one more, and the selected one. Out of any
  /// one-off.
  SetupStatus withGroup(String id) => SetupStatus(
    personId: personId,
    hasProfile: true,
    groupIds: groupIds.contains(id) ? groupIds : [...groupIds, id],
    groupId: id,
  );

  /// Inside the one-off with event [id] (Sprint 17). The selected group
  /// stays, to go back to.
  SetupStatus inOneOff(String id) => SetupStatus(
    personId: personId,
    hasProfile: hasProfile,
    groupIds: groupIds,
    groupId: groupId,
    oneOffId: id,
  );

  /// Out of the one-off with event [id], having left it or lost it: back
  /// in the selected group, or in none.
  SetupStatus withoutOneOff(String id) => oneOffId != id
      ? this
      : SetupStatus(
          personId: personId,
          hasProfile: hasProfile,
          groupIds: groupIds,
          groupId: groupId,
        );

  /// [id] selected. A group they aren't in, as far as the phone knows, is
  /// added, as the group selector's list may know of it first.
  SetupStatus selecting(String id) => withGroup(id);

  /// Out of [id], having left it or been removed from it. When it was the
  /// selected one, the first that remains is selected; with none left
  /// they are in no group.
  SetupStatus withoutGroup(String id) {
    final rest = [
      for (final each in groupIds)
        if (each != id) each,
    ];
    return SetupStatus(
      personId: personId,
      hasProfile: hasProfile,
      groupIds: rest,
      groupId: rest.isEmpty
          ? null
          : (groupId == id || !rest.contains(groupId) ? rest.first : groupId),
      oneOffId: oneOffId,
    );
  }

  /// The groups the server says they are in now: the selected one stays
  /// selected while it is one of them, or else the first is.
  SetupStatus withGroups(List<String> ids) => SetupStatus(
    personId: personId,
    hasProfile: hasProfile,
    groupIds: List.unmodifiable(ids),
    groupId: ids.isEmpty ? null : (ids.contains(groupId) ? groupId : ids.first),
    oneOffId: oneOffId,
  );

  @override
  bool operator ==(Object other) =>
      other is SetupStatus &&
      other.personId == personId &&
      other.hasProfile == hasProfile &&
      listEquals(other.groupIds, groupIds) &&
      other.groupId == groupId &&
      other.oneOffId == oneOffId;

  @override
  int get hashCode => Object.hash(
    personId,
    hasProfile,
    Object.hashAll(groupIds),
    groupId,
    oneOffId,
  );

  @override
  String toString() =>
      'SetupStatus($personId, $hasProfile, $groupIds, $groupId'
      '${oneOffId == null ? '' : ', one-off $oneOffId'})';
}
