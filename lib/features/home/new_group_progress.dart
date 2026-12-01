import 'package:flutter/foundation.dart';

import '../crew/crew_group.dart';

/// Where a new group stands on Home's two steps (MvpHomeNew,
/// MvpHomeNewJoined): step 1, Invite friends, is ticked once anyone but
/// you is in, and step 2, Start an event, is the main action from then on.
@immutable
class NewGroupProgress {
  const NewGroupProgress({
    required this.groupName,
    required this.friends,
    this.photoPath,
  });

  /// [group] as [personId] sees it.
  factory NewGroupProgress.of(CrewGroup group, String personId) =>
      NewGroupProgress(
        groupName: group.name,
        friends: group.others(personId),
        photoPath: group.photoPath,
      );

  final String groupName;

  /// The group photo's path, or null while the letter tile stands in
  /// (`CrewGroup.photoPath`).
  final String? photoPath;

  /// Everyone in the group but you, in the order they joined.
  final List<CrewMember> friends;

  /// True once a friend has joined: step 1 is ticked.
  bool get invited => friends.isNotEmpty;
}
