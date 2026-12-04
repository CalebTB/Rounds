import 'package:flutter/foundation.dart';

import '../../../core/widgets/widgets.dart';
import '../../crew/crew_group.dart';

/// The group's people as the bring list draws them: each member's first
/// name and face, by their id, from the event's group
/// (`crewGroupProvider(list.groupId)`). Someone who left isn't here, and
/// their claims are cleared on the server when they leave.
@immutable
class BringFaces {
  const BringFaces(this.crew);

  final CrewGroup crew;

  /// [id]'s first name, or null once they have left the group.
  String? nameOf(String id) => crew.member(id)?.firstName;

  /// [id]'s face, or null once they have left the group.
  AvatarPerson? faceOf(String id) {
    final member = crew.member(id);
    if (member == null) return null;
    return (
      name: member.firstName,
      color: AvatarColor.forJoinOrder(member.joinOrder),
      photo: null,
      id: member.id,
    );
  }

  @override
  bool operator ==(Object other) => other is BringFaces && other.crew == crew;

  @override
  int get hashCode => crew.hashCode;
}
