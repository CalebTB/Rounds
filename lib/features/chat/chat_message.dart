import 'package:flutter/foundation.dart';

import 'chat_line.dart';

export 'chat_line.dart';

/// What a chat message is: a person's text, or a grey system line for a
/// plan change. The same names as `event_messages.kind`.
enum ChatMessageKind {
  text('text'),
  system('system');

  const ChatMessageKind(this.wireName);

  /// The kind's name in `event_messages.kind`.
  final String wireName;

  /// The kind [name] stands for. Throws a [FormatException] for any other.
  static ChatMessageKind fromWire(Object? name) {
    for (final kind in values) {
      if (kind.wireName == name) return kind;
    }
    throw FormatException('Not a chat message kind', name);
  }
}

/// One message in an event's chat (Sprint 9): one flat thread per event,
/// text only, read oldest first. Everyone in the group reads and posts,
/// whatever their RSVP.
///
/// A text message has its [authorId] and [body]. A system line has
/// neither: its [line] says what changed, and the phone words it.
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.eventId,
    required this.kind,
    required this.body,
    required this.sentAt,
    this.authorId,
    this.clientId,
    this.line,
  });

  final String id;
  final String eventId;

  /// Who sent it; null for a system line.
  final String? authorId;

  final ChatMessageKind kind;

  /// The text, trimmed by the server, perhaps of several lines; empty for
  /// a system line.
  final String body;

  /// The id the sending phone gave it, so a retried send returns this
  /// message rather than posting a second (`send_message`). It matches a
  /// waiting message in the outbox (`ChatOutboxEntry.clientId`) to the
  /// message it became. Null where it isn't read: a summary's last
  /// message (`ChatSummary.last`).
  final String? clientId;

  /// When the server took it: an exact moment, in UTC. Show it with
  /// `zone.wallClock(sentAt)`.
  final DateTime sentAt;

  /// For a system line, what changed; null for a text message, and for a
  /// system line this build can't read, which the thread leaves out.
  final ChatLine? line;

  /// Whether it is a grey system line rather than a person's message.
  bool get isSystem => kind == ChatMessageKind.system;

  /// Reads one `event_messages` row, as PostgREST returns it, or as
  /// `send_message` returns it: `id`, `event_id`, `user_id`, `kind`,
  /// `body`, `client_id`, `data` and `created_at`.
  ///
  /// Throws a [FormatException] or a [TypeError] for a row it can't read.
  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    final kind = ChatMessageKind.fromWire(row['kind']);
    return ChatMessage(
      id: row['id'] as String,
      eventId: row['event_id'] as String,
      authorId: row['user_id'] as String?,
      kind: kind,
      body: row['body'] as String? ?? '',
      clientId: row['client_id'] as String?,
      sentAt: DateTime.parse(row['created_at'] as String).toUtc(),
      line: kind == ChatMessageKind.system ? _line(row['data']) : null,
    );
  }

  /// The message as the row [ChatMessage.fromRow] reads, for the copy
  /// kept on the phone (`ChatThreadCopy`). A system line this build
  /// couldn't read keeps no `data`, and reads back the same: left out.
  Map<String, Object?> toRow() => {
    'id': id,
    'event_id': eventId,
    'user_id': authorId,
    'kind': kind.wireName,
    'body': body,
    'client_id': clientId,
    'data': line?.toData(),
    'created_at': sentAt.toUtc().toIso8601String(),
  };

  static ChatLine? _line(Object? data) =>
      data is Map<String, dynamic> ? ChatLine.fromData(data) : null;

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.id == id &&
      other.eventId == eventId &&
      other.authorId == authorId &&
      other.kind == kind &&
      other.body == body &&
      other.clientId == clientId &&
      other.sentAt == sentAt &&
      other.line == line;

  @override
  int get hashCode =>
      Object.hash(id, eventId, authorId, kind, body, clientId, sentAt, line);

  @override
  String toString() => 'ChatMessage($id, ${kind.wireName})';
}
