import 'package:flutter/foundation.dart';

/// What Make an event in the crew chat's + opens New event with (Caleb,
/// Dec 16, 2026): the crew's group. The form opens as usual, with no
/// banner, for that group; once it is sent it closes back to the chat with
/// the new event's id, and its card lands there.
@immutable
class EventFromCrewChat {
  const EventFromCrewChat(this.groupId);

  /// The group whose crew chat it was opened from.
  final String groupId;

  @override
  bool operator ==(Object other) =>
      other is EventFromCrewChat && other.groupId == groupId;

  @override
  int get hashCode => groupId.hashCode;
}
