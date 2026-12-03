import 'package:flutter/foundation.dart';

import '../../../core/widgets/widgets.dart';
import '../../crew/crew_group.dart';

/// The group's people as the Secret Santa screen draws them: each
/// member's first name and face, by their id, from the group the
/// signed-in person is in. Someone who left the group isn't here.
@immutable
class SantaPeople {
  const SantaPeople(this.crew);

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

  /// The faces of [ids] still in the group, in their order.
  List<AvatarPerson> facesOf(Iterable<String> ids) => [
    for (final id in ids) ?faceOf(id),
  ];

  @override
  bool operator ==(Object other) => other is SantaPeople && other.crew == crew;

  @override
  int get hashCode => crew.hashCode;
}
