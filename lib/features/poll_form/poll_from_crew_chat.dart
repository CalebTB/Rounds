import 'package:flutter/foundation.dart';

/// What Start a date poll in the crew chat's + opens Start a poll with
/// (Caleb, Dec 16, 2026): the crew's group. The form opens empty, with no
/// banner, for that group; once it is sent it closes back to the chat with
/// the poll's id, and its card lands there.
@immutable
class PollFromCrewChat {
  const PollFromCrewChat(this.groupId);

  /// The group whose crew chat it was opened from.
  final String groupId;

  @override
  bool operator ==(Object other) =>
      other is PollFromCrewChat && other.groupId == groupId;

  @override
  int get hashCode => groupId.hashCode;
}
