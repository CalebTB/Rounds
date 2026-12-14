import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';

/// Hears one group's crew chat live, by the group's id, while something
/// watches it (`WhileShown`): each change reads the crew chat's summary
/// again (`chatSummaryProvider`), quietly, keeping what shows while it
/// does, so the Crew tab's card follows its count and last line without a
/// pull down, as the event page's Chat card does (`liveChatCardProvider`).
///
/// Let go, it stops listening. With no connection it is quiet, and the
/// card still reads when the tab opens, comes back from the chat, or is
/// pulled down.
final liveCrewChatCardProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  final room = ChatRoom.group(groupId);
  final changes = ref
      .watch(chatRepositoryProvider)
      .changes(room)
      .listen((_) => ref.invalidate(chatSummaryProvider(room)));
  ref.onDispose(changes.cancel);
});
