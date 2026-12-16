import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/no_retry.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_message.dart';
import 'chat_providers.dart';
import 'chat_thread_controller.dart';

/// What a reply's quote shows (chat piece 1, V2ChatReply and
/// V2ChatReplyGone): the original, or why it can't.
@immutable
sealed class ChatQuote {
  const ChatQuote();
}

/// The original, to show by its sender's name and its first line.
final class ChatQuoteShown extends ChatQuote {
  const ChatQuoteShown(this.original);

  final ChatMessage original;

  /// The original's first line with words in it, trimmed: what the quote
  /// shows under the name.
  String get firstLine =>
      original.body
          .split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .firstOrNull ??
      '';

  /// What the quote shows under the name: [firstLine], or for a headcount,
  /// which has no words of its own, "Ask who's free", and for a poll
  /// "Poll" (Chat piece 2).
  String lineIn(AppLocalizations words) => switch (original.card) {
    ChatHeadcountCard() => words.crewChatAskWhosFree,
    ChatPollCard() => words.chatAddPoll,
    _ => firstLine,
  };

  @override
  bool operator ==(Object other) =>
      other is ChatQuoteShown && other.original == original;

  @override
  int get hashCode => original.hashCode;
}

/// The original was deleted: "Message deleted".
final class ChatQuoteDeleted extends ChatQuote {
  const ChatQuoteDeleted();

  @override
  bool operator ==(Object other) => other is ChatQuoteDeleted;

  @override
  int get hashCode => (ChatQuoteDeleted).hashCode;
}

/// The original is there but not for this person: its sender is blocked,
/// or they reported it. "Message hidden".
final class ChatQuoteHidden extends ChatQuote {
  const ChatQuoteHidden();

  @override
  bool operator ==(Object other) => other is ChatQuoteHidden;

  @override
  int get hashCode => (ChatQuoteHidden).hashCode;
}

/// What of a message says which quote it shows: its chat, the original
/// while it is there, and the original's id as sent.
typedef ChatReplyOf = ({ChatRoom room, String? replyToId, String? quotedId});

extension ChatMessageReplyOf on ChatMessage {
  /// What [chatQuoteProvider] takes for this message.
  ChatReplyOf get replyOf =>
      (room: room, replyToId: replyToId, quotedId: quotedId);
}

/// A message read by its room and id, for a quote whose original isn't in
/// the thread read: null when the caller can't see it. Read once while its
/// quote shows; a failed read isn't tried again by itself.
final chatOriginalProvider = FutureProvider.autoDispose
    .family<ChatMessage?, ({ChatRoom room, String messageId})>(
      (ref, original) => ref
          .watch(chatRepositoryProvider)
          .message(original.room, original.messageId),
      retry: noAutomaticRetry,
    );

/// The quote a message shows, by its [ChatReplyOf] (`message.replyOf`):
/// null for a message that isn't a reply, and while its original is being
/// read or couldn't be.
///
/// A deleted original is [ChatQuoteDeleted]. One in the thread read shows
/// from there, as it changes; one the person reported is
/// [ChatQuoteHidden]. Any other is read by its id
/// ([chatOriginalProvider]): one the server won't give, a blocked sender's,
/// is hidden.
final chatQuoteProvider = Provider.autoDispose.family<ChatQuote?, ChatReplyOf>((
  ref,
  reply,
) {
  final originalId = reply.replyToId;
  if (originalId == null) {
    return reply.quotedId == null ? null : const ChatQuoteDeleted();
  }
  final (shown, reported) = ref.watch(
    chatThreadProvider(reply.room).select((state) {
      final thread = state.thread;
      return (
        thread?.messages
            .where((message) => message.id == originalId)
            .firstOrNull,
        thread?.reported.contains(originalId) ?? false,
      );
    }),
  );
  if (reported) return const ChatQuoteHidden();
  if (shown != null) return ChatQuoteShown(shown);
  return switch (ref.watch(
    chatOriginalProvider((room: reply.room, messageId: originalId)),
  )) {
    AsyncData(value: final original?) => ChatQuoteShown(original),
    AsyncData() => const ChatQuoteHidden(),
    _ => null,
  };
});
