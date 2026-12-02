import 'package:flutter/foundation.dart';

import 'chat_message.dart';

/// One event's chat as the signed-in person sees it from outside: what the
/// event page's Chat card shows (MvpEvent: "Priya: anyone doing green
/// beans?" and 3 new), and the mute bell and New line's starting values
/// for the chat screen. From `chat_summary`.
@immutable
class ChatSummary {
  const ChatSummary({
    required this.last,
    required this.unreadCount,
    required this.muted,
    required this.readAt,
  });

  /// A chat nobody has written in, never read and not muted.
  const ChatSummary.empty()
    : last = null,
      unreadCount = 0,
      muted = false,
      readAt = null;

  /// The newest message they can see: not from someone they blocked, and
  /// not one they reported. Null with none. Its `clientId` isn't read.
  final ChatMessage? last;

  /// How many messages came after [readAt] (all, if never read) that they
  /// can see, leaving out their own and a grey line for their own change.
  final int unreadCount;

  /// Whether they muted this chat's pushes with its bell.
  final bool muted;

  /// When they last read the chat, in UTC; null if never.
  final DateTime? readAt;

  /// Reads `chat_summary`'s one row for the event with [eventId]:
  /// `last_message_id`, `last_message_kind`, `last_message_user_id`,
  /// `last_message_body`, `last_message_data`, `last_message_at` (all null
  /// with no message), `unread_count`, `chat_muted` and `chat_read_at`.
  ///
  /// Throws a [FormatException] or a [TypeError] for a row it can't read.
  factory ChatSummary.fromRow(
    Map<String, dynamic> row, {
    required String eventId,
  }) {
    final lastId = row['last_message_id'] as String?;
    final readAt = row['chat_read_at'] as String?;
    return ChatSummary(
      last: lastId == null
          ? null
          : ChatMessage.fromRow({
              'id': lastId,
              'event_id': eventId,
              'user_id': row['last_message_user_id'],
              'kind': row['last_message_kind'],
              'body': row['last_message_body'],
              'data': row['last_message_data'],
              'created_at': row['last_message_at'],
            }),
      unreadCount: (row['unread_count'] as num?)?.toInt() ?? 0,
      muted: row['chat_muted'] as bool? ?? false,
      readAt: readAt == null ? null : DateTime.parse(readAt).toUtc(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChatSummary &&
      other.last == last &&
      other.unreadCount == unreadCount &&
      other.muted == muted &&
      other.readAt == readAt;

  @override
  int get hashCode => Object.hash(last, unreadCount, muted, readAt);

  @override
  String toString() =>
      'ChatSummary(${last?.id}, $unreadCount unread, muted: $muted)';
}
