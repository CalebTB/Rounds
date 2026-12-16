import 'package:flutter/foundation.dart';

import '../chat/chat_message.dart';

/// The message a plan is made from (Chat piece 4): what the form's "From
/// your message" banner quotes, and what `bring_from_message` and
/// `mark_made_from_message` name.
@immutable
class PlanSource {
  const PlanSource({
    required this.messageId,
    required this.room,
    required this.authorId,
    required this.text,
    this.authorName,
  });

  /// The [message] as [viewerId] reads it; [authorName] is its sender's
  /// name, left out when [viewerId] sent it.
  factory PlanSource.of(
    ChatMessage message, {
    required String? viewerId,
    required String authorName,
  }) {
    final own = message.authorId != null && message.authorId == viewerId;
    return PlanSource(
      messageId: message.id,
      room: message.room,
      authorId: message.authorId ?? '',
      text: message.body,
      authorName: own ? null : authorName,
    );
  }

  final String messageId;

  /// Its chat: an event's (it has an event for a bring list or a cost) or
  /// a crew chat (only an event or a date poll, for its group).
  final ChatRoom room;

  final String authorId;

  /// Its words, as sent.
  final String text;

  /// Its sender's name, or null when it is your own: the banner reads
  /// "From your message".
  final String? authorName;

  /// Whether the person holding it sent it.
  bool get own => authorName == null;

  @override
  bool operator ==(Object other) =>
      other is PlanSource &&
      other.messageId == messageId &&
      other.room == room &&
      other.authorId == authorId &&
      other.text == text &&
      other.authorName == authorName;

  @override
  int get hashCode => Object.hash(messageId, room, authorId, text, authorName);
}
