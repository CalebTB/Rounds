import 'package:flutter/foundation.dart';

import 'chat_card.dart';
import 'chat_line.dart';
import 'chat_reaction.dart';
import 'chat_room.dart';

export 'chat_card.dart';
export 'chat_line.dart';
export 'chat_reaction.dart';
export 'chat_room.dart';

/// What a chat message is: a person's text, or a grey system line for a
/// plan change. The same names as `event_messages.kind`, and [unknown] for
/// a kind a newer build sends that this one can't read (chat piece 1).
enum ChatMessageKind {
  text('text'),
  system('system'),

  /// A headcount card in a crew chat (Chat piece 2): [ChatHeadcountCard].
  headcount('headcount'),

  /// The event a headcount became, in a crew chat (Chat piece 2):
  /// [ChatEventCard].
  event('event'),

  /// A poll (Chat piece 2): [ChatPollCard]. In a crew chat its own kind;
  /// in an event chat a grey line the server writes as `system` with
  /// `data.line` `poll`, read as this kind.
  poll('poll'),

  /// A card Rounds posts about an event's photos (photos-2):
  /// [ChatPhotoCard]. The server writes it as a grey line, `system` with
  /// `data.line` `photos_ask` or `photos_last_call`, read as this kind.
  photos('photos'),

  /// A kind this build doesn't know: the thread reads "Update Rounds to
  /// see this" in its place, never failing the whole chat.
  unknown('unknown');

  const ChatMessageKind(this.wireName);

  /// The kind's name in `event_messages.kind`.
  final String wireName;

  /// The kind [name] stands for, or [unknown] for any other.
  static ChatMessageKind fromWire(Object? name) {
    for (final kind in values) {
      if (kind.wireName == name) return kind;
    }
    return unknown;
  }
}

/// One message in an event's chat (Sprint 9): one flat thread per event,
/// text only, read oldest first. Everyone in the group reads and posts,
/// whatever their RSVP.
///
/// A text message has its [authorId] and [body]. A system line has
/// neither: its [line] says what changed, and the phone words it.
///
/// From chat piece 1 a text message may answer another ([replyToId],
/// [quotedId]), name people ([mentions]) and carry reactions
/// ([reactions]).
@immutable
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.room,
    required this.kind,
    required this.body,
    required this.sentAt,
    this.authorId,
    this.clientId,
    this.line,
    this.replyToId,
    this.quotedId,
    this.mentions = const [],
    this.reactions = ChatReactions.none,
    this.card,
  });

  final String id;

  /// The chat it was sent in: an event's, or a group's crew chat.
  final ChatRoom room;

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

  /// The message this one answers, while it is still there
  /// (`event_messages.reply_to_id`); null when it isn't a reply, and when
  /// the original was deleted ([replyGone]).
  final String? replyToId;

  /// The id of the message this one answers, as it was sent (`data`'s
  /// `reply_to`), kept after the original is deleted; null when it isn't
  /// a reply.
  final String? quotedId;

  /// The people it names, by profile id (`data`'s `mentions`), in the
  /// order sent; empty for none.
  final List<String> mentions;

  /// Who reacted, and with what. Read with the page, not from the row
  /// (`ChatRepository.messages`), and changed in place as heard live.
  final ChatReactions reactions;

  /// For a card ([ChatMessageKind.headcount], [ChatMessageKind.event],
  /// [ChatMessageKind.poll] or [ChatMessageKind.photos]), what it holds;
  /// null for any other kind.
  final ChatCard? card;

  /// Whether it is a grey system line rather than a person's message.
  bool get isSystem => kind == ChatMessageKind.system;

  /// Whether it is of a kind this build can't read: "Update Rounds to see
  /// this".
  bool get isUnknown => kind == ChatMessageKind.unknown;

  /// Whether it answers another message, there or gone.
  bool get isReply => quotedId != null || replyToId != null;

  /// Whether it answers a message that has since been deleted: its quote
  /// reads "Message deleted".
  bool get replyGone => quotedId != null && replyToId == null;

  /// The same message with [reactions].
  ChatMessage withReactions(ChatReactions reactions) => ChatMessage(
    id: id,
    room: room,
    kind: kind,
    body: body,
    sentAt: sentAt,
    authorId: authorId,
    clientId: clientId,
    line: line,
    replyToId: replyToId,
    quotedId: quotedId,
    mentions: mentions,
    reactions: reactions,
    card: card,
  );

  /// Reads one `event_messages` row, as PostgREST returns it, or as
  /// `send_message` returns it: `id`, `event_id`, `user_id`, `kind`,
  /// `body`, `client_id`, `reply_to_id`, `data` and `created_at`; and the
  /// phone's copy ([toRow]), which adds `reactions`. A crew chat's row
  /// names its `group_id` in place of `event_id` ([ChatRoom.fromRow]). A kind it doesn't
  /// know reads as [ChatMessageKind.unknown], and a reply, mention or
  /// reaction it can't read is left out.
  ///
  /// Throws a [FormatException] or a [TypeError] for a row without its
  /// id, room or moment.
  factory ChatMessage.fromRow(Map<String, dynamic> row) {
    final data = row['data'];
    final pollLine = _isPollLine(row['kind'], data);
    final read = pollLine
        ? ChatMessageKind.poll
        : _isPhotoLine(row['kind'], data)
        ? ChatMessageKind.photos
        : ChatMessageKind.fromWire(row['kind']);
    final card = ChatCard.fromData(read.wireName, data);
    // A card whose ids can't be read is shown as a kind this build can't.
    final kind = _isCard(read) && card == null ? ChatMessageKind.unknown : read;
    final text = kind == ChatMessageKind.text && data is Map<String, dynamic>;
    return ChatMessage(
      id: row['id'] as String,
      room: ChatRoom.fromRow(row),
      // An event chat's poll line has no writer: whoever asked is its
      // author here, as a crew chat's poll card has its asker.
      authorId: pollLine
          ? _id((data as Map<String, dynamic>)['actor_id'])
          : row['user_id'] as String?,
      kind: kind,
      body: row['body'] as String? ?? '',
      clientId: row['client_id'] as String?,
      sentAt: DateTime.parse(row['created_at'] as String).toUtc(),
      line: kind == ChatMessageKind.system ? _line(data) : null,
      replyToId: kind == ChatMessageKind.text ? _id(row['reply_to_id']) : null,
      quotedId: text ? _id(data['reply_to']) : null,
      mentions: text ? _ids(data['mentions']) : const [],
      reactions: ChatReactions.fromJson(row['reactions']),
      card: card,
    );
  }

  static bool _isCard(ChatMessageKind kind) =>
      kind == ChatMessageKind.headcount ||
      kind == ChatMessageKind.event ||
      kind == ChatMessageKind.poll ||
      kind == ChatMessageKind.photos;

  /// Whether a row is an event chat's poll line (`system`, `data`
  /// `{line: 'poll', poll_id, actor_id}`, Part A), read as a poll card. A
  /// poll line without its poll's id stays a grey line this build can't
  /// read, which the thread leaves out.
  static bool _isPollLine(Object? kind, Object? data) =>
      kind == ChatMessageKind.system.wireName &&
      data is Map<String, dynamic> &&
      data['line'] == 'poll' &&
      _id(data['poll_id']) != null;

  /// Whether a row is one of the lines Rounds posts about an event's
  /// photos (photos-2), read as a card. One whose parts can't be read stays
  /// a grey line this build can't read, which the thread leaves out.
  static bool _isPhotoLine(Object? kind, Object? data) =>
      kind == ChatMessageKind.system.wireName &&
      data is Map<String, dynamic> &&
      ChatPhotoCard.fromLine(data) != null;

  /// The message as the row [ChatMessage.fromRow] reads, for the copy
  /// kept on the phone (`ChatThreadCopy`), with its reactions. A system
  /// line this build couldn't read keeps no `data`, and reads back the
  /// same: left out.
  Map<String, Object?> toRow() => {
    'id': id,
    ...room.toRow(),
    'user_id': authorId,
    'kind': kind.wireName,
    'body': body,
    'client_id': clientId,
    'reply_to_id': replyToId,
    'data': line?.toData() ?? card?.toData() ?? _textData(),
    'created_at': sentAt.toUtc().toIso8601String(),
    if (!reactions.isEmpty) 'reactions': reactions.toJson(),
  };

  /// A text message's `data`, as the server writes it, or null with
  /// nothing in it.
  Map<String, Object?>? _textData() {
    if (quotedId == null && mentions.isEmpty) return null;
    return {
      if (quotedId != null) 'reply_to': quotedId,
      if (mentions.isNotEmpty) 'mentions': mentions,
    };
  }

  static ChatLine? _line(Object? data) =>
      data is Map<String, dynamic> ? ChatLine.fromData(data) : null;

  static String? _id(Object? id) => id is String && id.isNotEmpty ? id : null;

  static List<String> _ids(Object? ids) =>
      ids is List ? List.unmodifiable([...ids.whereType<String>()]) : const [];

  @override
  bool operator ==(Object other) =>
      other is ChatMessage &&
      other.id == id &&
      other.room == room &&
      other.authorId == authorId &&
      other.kind == kind &&
      other.body == body &&
      other.clientId == clientId &&
      other.sentAt == sentAt &&
      other.line == line &&
      other.replyToId == replyToId &&
      other.quotedId == quotedId &&
      listEquals(other.mentions, mentions) &&
      other.reactions == reactions &&
      other.card == card;

  @override
  int get hashCode => Object.hash(
    id,
    room,
    authorId,
    kind,
    body,
    clientId,
    sentAt,
    line,
    replyToId,
    quotedId,
    Object.hashAll(mentions),
    reactions,
    card,
  );

  @override
  String toString() => 'ChatMessage($id, ${kind.wireName})';
}
