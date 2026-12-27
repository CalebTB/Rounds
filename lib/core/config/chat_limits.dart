import 'package:flutter/foundation.dart';

/// Chat's limits, from `app_config` (Sprint 9): a message's most
/// characters ([messageMaxLength], `chat_message_max_length`), counted as
/// the server counts them, in code points (`String.runes`), and how many
/// days after the event its chat is cleared ([keepDays],
/// `chat_keep_days`), which the notice and its countdown say. A group with
/// Rounds+ keeps its events' chats longer: ask `eventChatDaysProvider` for
/// an event's own (photos-2). The app writes no number of its own.
@immutable
class ChatLimits {
  const ChatLimits({required this.messageMaxLength, required this.keepDays});

  final int messageMaxLength;
  final int keepDays;

  @override
  bool operator ==(Object other) =>
      other is ChatLimits &&
      other.messageMaxLength == messageMaxLength &&
      other.keepDays == keepDays;

  @override
  int get hashCode => Object.hash(messageMaxLength, keepDays);

  @override
  String toString() =>
      'ChatLimits($messageMaxLength characters, $keepDays days)';
}
