import 'package:flutter/foundation.dart';

import 'chat_message.dart';

/// One event's chat as the signed-in person reads it: the messages the
/// server lets them see, oldest first (a blocked person's are never
/// among them), which of those they reported, whether they muted it, and
/// where the New line goes.
@immutable
class ChatThread {
  const ChatThread({
    required this.messages,
    required this.reported,
    required this.muted,
    this.firstUnreadId,
  });

  final List<ChatMessage> messages;

  /// The ids of the messages they reported: each shows "You reported this
  /// message" in its place (MvpChatReported).
  final Set<String> reported;

  /// Whether they muted this chat's pushes with its bell (MvpChatMuted).
  final bool muted;

  /// The message the New line goes above (MvpChat), or null for none.
  final String? firstUnreadId;

  ChatThread copyWith({
    List<ChatMessage>? messages,
    Set<String>? reported,
    bool? muted,
  }) => ChatThread(
    messages: messages ?? this.messages,
    reported: reported ?? this.reported,
    muted: muted ?? this.muted,
    firstUnreadId: firstUnreadId,
  );

  /// The first message that came after [readBefore], when the chat was
  /// last read (every one, if never), leaving out [viewerId]'s own and a
  /// grey line about their own change, as the unread count does
  /// (`ChatSummary.unreadCount`). Null when none came.
  static String? firstUnread(
    List<ChatMessage> messages, {
    required DateTime? readBefore,
    required String? viewerId,
  }) {
    for (final message in messages) {
      if (readBefore != null && !message.sentAt.isAfter(readBefore)) continue;
      if (message.isSystem && message.line == null) continue;
      if (message.authorId != null && message.authorId == viewerId) continue;
      if (message.line?.actorId != null && message.line?.actorId == viewerId) {
        continue;
      }
      return message.id;
    }
    return null;
  }
}
