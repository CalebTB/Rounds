import 'chat_message.dart';

/// [messages] with [personId]'s reaction on the message [messageId] made
/// [reaction], or taken back when null, that one message changed in place
/// and every other kept as it is. The same list when it holds no such
/// message or nothing changes, so a change for another chat's message,
/// as a heard take-back may be, changes nothing.
List<ChatMessage> withReactionOn(
  List<ChatMessage> messages, {
  required String messageId,
  required String personId,
  required ChatReaction? reaction,
}) {
  final at = messages.indexWhere((message) => message.id == messageId);
  if (at < 0) return messages;
  final message = messages[at];
  final reactions = message.reactions.withReaction(personId, reaction);
  if (identical(reactions, message.reactions)) return messages;
  return List.unmodifiable([
    ...messages.sublist(0, at),
    message.withReactions(reactions),
    ...messages.sublist(at + 1),
  ]);
}

/// [messages] with [personId]'s reactions that are still on their way to
/// the server, by message id ([pending], null for a take-back), laid over
/// what was read, so a read that lands meanwhile never undoes one.
List<ChatMessage> withPendingReactions(
  List<ChatMessage> messages, {
  required String personId,
  required Map<String, ChatReaction?> pending,
}) {
  var out = messages;
  for (final MapEntry(key: messageId, value: reaction) in pending.entries) {
    out = withReactionOn(
      out,
      messageId: messageId,
      personId: personId,
      reaction: reaction,
    );
  }
  return out;
}

/// Whether a message can take a reaction: a person's message the server
/// has, a headcount or a poll (Chat piece 2), not a grey line or one this
/// build can't read (chat piece 1's default: no reaction on a grey line).
bool canTakeReaction(ChatMessage message) =>
    message.kind == ChatMessageKind.text ||
    message.kind == ChatMessageKind.headcount ||
    message.kind == ChatMessageKind.poll;
