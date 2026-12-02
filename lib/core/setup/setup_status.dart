import 'package:flutter/foundation.dart';

/// Where a signed-in person stands in getting set up: whether they have a
/// profile, and the group they are in.
@immutable
class SetupStatus {
  const SetupStatus({
    required this.personId,
    required this.hasProfile,
    this.groupId,
  });

  /// Whose status this is, so a status left over from someone who signed
  /// out is never read as the next person's.
  final String personId;
  final bool hasProfile;

  /// The group they are an active member of, or null.
  final String? groupId;

  SetupStatus withProfile() =>
      SetupStatus(personId: personId, hasProfile: true, groupId: groupId);

  SetupStatus withGroup(String id) =>
      SetupStatus(personId: personId, hasProfile: true, groupId: id);

  /// Out of the group: left it, or removed from it.
  SetupStatus withoutGroup() =>
      SetupStatus(personId: personId, hasProfile: hasProfile);

  @override
  bool operator ==(Object other) =>
      other is SetupStatus &&
      other.personId == personId &&
      other.hasProfile == hasProfile &&
      other.groupId == groupId;

  @override
  int get hashCode => Object.hash(personId, hasProfile, groupId);

  @override
  String toString() => 'SetupStatus($personId, $hasProfile, $groupId)';
}
