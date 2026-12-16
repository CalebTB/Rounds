import 'package:flutter/foundation.dart';

/// Which chat the chat code shows (Chat piece 2, Builds 20): an event's
/// chat ([EventChatRoom]) or a group's crew chat ([GroupChatRoom]). The
/// screen, the thread and its outbox, the copies kept on the phone, the
/// live changes and the repository all take a room, so the crew chat is
/// the event chat's code, not a copy of it.
///
/// Sealed, so a `switch` on a room names both, and the place each one's
/// own calls go is plain to see.
@immutable
sealed class ChatRoom {
  const ChatRoom();

  /// The chat of the event with [eventId].
  const factory ChatRoom.event(String eventId) = EventChatRoom;

  /// The crew chat of the group with [groupId].
  const factory ChatRoom.group(String groupId) = GroupChatRoom;

  /// The room a row or a kept entry names by its `event_id` or its
  /// `group_id` ([toRow]): a message as the server sends it, a waiting
  /// message, or a message in a kept copy. Everything written before
  /// Chat piece 2 names an event.
  ///
  /// Throws a [FormatException] for a row naming neither, and a
  /// [TypeError] for one naming it with something other than a string.
  factory ChatRoom.fromRow(Map<String, dynamic> row) {
    final eventId = row[EventChatRoom._column];
    if (eventId != null) return EventChatRoom(eventId as String);
    final groupId = row[GroupChatRoom._column];
    if (groupId != null) return GroupChatRoom(groupId as String);
    throw const FormatException('A chat row names no event and no group.');
  }

  /// The event's id for an event's chat, or null for a crew chat.
  String? get eventId;

  /// The group's id for a crew chat, or null for an event's chat.
  String? get groupId;

  /// The room's part of the keys the phone keeps its copies under: the
  /// event's id alone for an event's chat, exactly as before Chat piece 2,
  /// so copies kept by an earlier build still read; `group:` and the
  /// group's id for a crew chat. Ids are UUIDs, so the two never meet.
  String get storageKey;

  /// The room as a row's one column: `event_id` or `group_id`, as the
  /// server's message rows and every kept entry name it.
  Map<String, String> toRow();
}

/// An event's chat (Sprint 9): `event_messages` and its functions.
final class EventChatRoom extends ChatRoom {
  const EventChatRoom(this.eventId);

  static const _column = 'event_id';

  @override
  final String eventId;

  @override
  String? get groupId => null;

  @override
  String get storageKey => eventId;

  @override
  Map<String, String> toRow() => {_column: eventId};

  @override
  bool operator ==(Object other) =>
      other is EventChatRoom && other.eventId == eventId;

  @override
  int get hashCode => Object.hash(EventChatRoom, eventId);

  @override
  String toString() => 'ChatRoom.event($eventId)';
}

/// A group's crew chat (Chat piece 2): `group_messages` and its functions.
final class GroupChatRoom extends ChatRoom {
  const GroupChatRoom(this.groupId);

  static const _column = 'group_id';
  static const _keyPrefix = 'group:';

  @override
  final String groupId;

  @override
  String? get eventId => null;

  @override
  String get storageKey => '$_keyPrefix$groupId';

  @override
  Map<String, String> toRow() => {_column: groupId};

  @override
  bool operator ==(Object other) =>
      other is GroupChatRoom && other.groupId == groupId;

  @override
  int get hashCode => Object.hash(GroupChatRoom, groupId);

  @override
  String toString() => 'ChatRoom.group($groupId)';
}
