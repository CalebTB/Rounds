import 'package:flutter/foundation.dart';

/// Where a signed-in person stands in getting set up: whether they have a
/// profile, the groups they are in, and the one selected (Sprint 16).
@immutable
class SetupStatus {
  const SetupStatus({
    required this.personId,
    required this.hasProfile,
    this.groupIds = const [],
    this.groupId,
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

  SetupStatus withProfile() => SetupStatus(
    personId: personId,
    hasProfile: true,
    groupIds: groupIds,
    groupId: groupId,
  );

  /// A group started or joined: one more, and the selected one.
  SetupStatus withGroup(String id) => SetupStatus(
    personId: personId,
    hasProfile: true,
    groupIds: groupIds.contains(id) ? groupIds : [...groupIds, id],
    groupId: id,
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
    );
  }

  /// The groups the server says they are in now: the selected one stays
  /// selected while it is one of them, or else the first is.
  SetupStatus withGroups(List<String> ids) => SetupStatus(
    personId: personId,
    hasProfile: hasProfile,
    groupIds: List.unmodifiable(ids),
    groupId: ids.isEmpty ? null : (ids.contains(groupId) ? groupId : ids.first),
  );

  @override
  bool operator ==(Object other) =>
      other is SetupStatus &&
      other.personId == personId &&
      other.hasProfile == hasProfile &&
      listEquals(other.groupIds, groupIds) &&
      other.groupId == groupId;

  @override
  int get hashCode =>
      Object.hash(personId, hasProfile, Object.hashAll(groupIds), groupId);

  @override
  String toString() =>
      'SetupStatus($personId, $hasProfile, $groupIds, $groupId)';
}
