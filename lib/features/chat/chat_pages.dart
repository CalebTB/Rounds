import 'chat_message.dart';

/// The chat's order, as the server sorts it: by when each message was
/// sent, then by id for two sent at the same moment. Below 0 when [a]
/// comes before [b].
int compareChatOrder(ChatMessage a, ChatMessage b) {
  final at = a.sentAt.compareTo(b.sentAt);
  return at != 0 ? at : a.id.compareTo(b.id);
}

/// What shows once the newest page is read again, over [shown], the
/// messages read so far (oldest first), with [limit] the page's size.
///
/// The newest page has the last word over its own stretch of time: a
/// message there that it doesn't have was deleted, and one it has is as
/// the server has it now. The older pages read before stay, as they were.
///
/// With fewer than [limit] the page is the whole chat. And when [shown]
/// ends before the page starts, messages may have come between the two
/// that neither has, so only the page shows, and the older pages are read
/// again as the reader scrolls up. Nothing is ever shown twice.
List<ChatMessage> mergeNewestPage(
  List<ChatMessage> shown,
  List<ChatMessage> newest, {
  required int limit,
}) {
  if (newest.length < limit || newest.isEmpty || shown.isEmpty) {
    return List.unmodifiable(newest);
  }
  final start = newest.first;
  if (compareChatOrder(shown.last, start) < 0) return List.unmodifiable(newest);
  return List.unmodifiable([
    for (final message in shown)
      if (compareChatOrder(message, start) < 0) message,
    ...newest,
  ]);
}

/// [shown] with [older], a page read before its first message, in front:
/// only the ones that come before it, so a seam never shows one twice.
List<ChatMessage> prependOlderPage(
  List<ChatMessage> older,
  List<ChatMessage> shown,
) {
  if (shown.isEmpty) return List.unmodifiable(older);
  final first = shown.first;
  return List.unmodifiable([
    for (final message in older)
      if (compareChatOrder(message, first) < 0) message,
    ...shown,
  ]);
}
