import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/chat_room.dart';
import '../events/events_providers.dart';
import 'plan_reads.dart';

/// Who an event or a date poll made from a chat message is for (Chat
/// piece 4, Builds 5 and 6): the crew chat's group, or in an event's chat
/// that event's group and circle. `mark_made_from_message` takes only a
/// thing made in the chat's own group.
@immutable
class PlanAudience {
  const PlanAudience({required this.groupId, this.circleId});

  final String groupId;

  /// The event's circle, or null for the whole group.
  final String? circleId;

  @override
  bool operator ==(Object other) =>
      other is PlanAudience &&
      other.groupId == groupId &&
      other.circleId == circleId;

  @override
  int get hashCode => Object.hash(groupId, circleId);
}

/// [room]'s audience, read from its event for an event's chat. Null when
/// the event can't be read, or is a one-off, which has no group to make
/// an event in.
Future<PlanAudience?> planAudienceOf(
  ProviderContainer container,
  ChatRoom room,
) async {
  switch (room) {
    case GroupChatRoom(:final groupId):
      return PlanAudience(groupId: groupId);
    case EventChatRoom(:final eventId):
      final detail = await readOnce(
        container,
        eventDetailProvider(eventId).future,
      );
      final groupId = detail?.event.groupId;
      if (groupId == null) return null;
      return PlanAudience(groupId: groupId, circleId: detail?.event.circleId);
  }
}
