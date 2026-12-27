import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/group_limits_providers.dart';
import '../events/events_providers.dart';
import 'chat_room.dart';

/// The group whose Rounds+ a chat goes by (limits-1, Builds 3): a crew
/// chat's own group, and an event chat's event's own group, not the one
/// selected. Null for a one-off's event, which has no group, and while
/// the event isn't read yet: such a chat has the six.
final chatGroupIdProvider = Provider.autoDispose.family<String?, ChatRoom>(
  (ref, room) => switch (room) {
    GroupChatRoom(:final groupId) => groupId,
    EventChatRoom(:final eventId) =>
      ref.watch(eventDetailProvider(eventId)).value?.event.groupId,
  },
);

/// Whether a chat's hold menu has the seventh spot, for any emoji: only
/// where its group has Rounds+ (`groupHasPlusProvider`, which answers at
/// once from what the phone remembers). Without it the spot isn't there,
/// and nothing says so (Caleb, Dec 27, 2026).
final chatAnyEmojiProvider = Provider.autoDispose.family<bool, ChatRoom>((
  ref,
  room,
) {
  final groupId = ref.watch(chatGroupIdProvider(room));
  if (groupId == null) return false;
  return ref.watch(groupHasPlusProvider(groupId)).value ?? false;
});

/// Reads the limits of [room]'s group again, quietly, after the server
/// refused an emoji there (`ChatPlusOnly`): Rounds+ ended while the phone
/// still showed the seventh spot. What the phone remembers follows, so
/// the spot is gone the next time the menu opens too.
Future<void> readChatLimitsAgain(Ref ref, ChatRoom room) async {
  final personId = ref.read(currentPersonProvider)?.id;
  final groupId = ref.read(chatGroupIdProvider(room));
  if (personId == null || groupId == null) return;
  final limits = groupLimitsOfProvider((personId: personId, groupId: groupId));
  // Held while it reads, so the answer has somewhere to land.
  final held = ref.listen(limits, (_, _) {});
  try {
    await ref.read(limits.notifier).readAgain();
  } finally {
    held.close();
  }
}
