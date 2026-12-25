import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../chat/chat_providers.dart';
import '../chat/chat_room.dart';

/// Hears one event's chat live, by the event's id, while something
/// watches it (`WhileShown`): each change reads the chat's summary again
/// (`chatSummaryProvider`), quietly, keeping what shows while it does, so
/// the event page's Chat card follows its count and last line without a
/// pull down (Sprint 9's phone finding 3).
///
/// Let go, it stops listening. With no connection it is quiet, and the
/// card still reads when the page opens, comes back from the chat, or is
/// pulled down.
final liveChatCardProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final changes = ref
      .watch(chatRepositoryProvider)
      .changes(ChatRoom.event(eventId))
      .listen(
        (_) => ref.invalidate(chatSummaryProvider(ChatRoom.event(eventId))),
      );
  ref.onDispose(changes.cancel);
});
