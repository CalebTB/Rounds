import 'chat_failure.dart';
import 'chat_message.dart';
import 'chat_summary.dart';

export 'chat_failure.dart';

/// How many messages the chat reads at a time (Sprint 14.5): the thread
/// opens on the newest this many, and each scroll towards the top reads
/// this many older. Plenty to fill a screen; few enough that a thread of
/// thousands opens as fast as a short one.
const chatPageSize = 100;

/// The chats: the messages, the signed-in person's reports, mute and
/// read state, the reactions, and the messages and reactions as they come.
/// Only this knows `event_messages`, `message_reactions`, `reports` and the
/// chat's server functions (Sprint 9, chat piece 1).
///
/// Every method but [reportedMessageIds] takes the [ChatRoom] it is for:
/// an event's chat, or a group's crew chat (Chat piece 2), whose messages
/// and functions are its own.
///
/// The access rules do the hiding: a person reads only their group's
/// chats, and never a message from someone they blocked. A message they
/// reported is still read, so the thread can say "You reported this
/// message" in its place ([reportedMessageIds]).
///
/// Every method throws a `ChatFailure` when it doesn't work, told apart by
/// the server's SQLSTATE alone; no answer at all is `offline`.
abstract interface class ChatRepository {
  /// The newest [limit] messages of the room's chat the caller can see that
  /// were sent before [before] (by sentAt, then id), oldest first. With no
  /// [before], the newest [limit]. Fewer than [limit] means there are no older.
  /// Each carries its reactions, read for the whole page at once.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused. An event the
  /// caller can't see reads as no messages.
  Future<List<ChatMessage>> messages(
    ChatRoom room, {
    ChatMessage? before,
    int limit = chatPageSize,
  });

  /// The oldest [limit] messages of the room's chat the caller can see
  /// that were sent at or after [from] (by sentAt, then id), oldest first:
  /// [from] itself comes first while it is still there. Fewer than [limit]
  /// means there are no newer. Each carries its reactions, as [messages]'
  /// do.
  ///
  /// How a chat opened on an old message reads on towards the newest
  /// (search-1 Part C), where [messages] reads back from them.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused.
  Future<List<ChatMessage>> messagesFrom(
    ChatRoom room,
    ChatMessage from, {
    int limit = chatPageSize,
  });

  /// The one message [messageId], as the caller may see it, without its
  /// reactions; null when there is none they can see: deleted, or from
  /// someone they blocked. A reply's quote reads its original this way
  /// when it isn't in the thread read.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused.
  Future<ChatMessage?> message(ChatRoom room, String messageId);

  /// The ids of every message the caller has reported and that still
  /// exists, in any chat.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused.
  Future<Set<String>> reportedMessageIds();

  /// Posts [body] in the room's chat as the caller, and returns the
  /// message as the server saved it, trimmed. [clientId] is the phone's own
  /// id for the send (`IdMaker`): sending again with the same one returns
  /// the first message and never posts twice.
  ///
  /// It answers [replyToId], a message in the same chat, when given, and
  /// names [mentions], people of the chat by profile id, when any.
  ///
  /// Throws a `ChatFailure`: offline (it may or may not have arrived; send
  /// again with the same [clientId]), notFound (no such event, or not the
  /// caller's group), cancelled, or refused (empty, too long, characters
  /// that can't be shown, a [clientId] used in another event, a
  /// [replyToId] that isn't a person's message in this chat, or a mention
  /// of someone outside it).
  Future<ChatMessage> send({
    required ChatRoom room,
    required String clientId,
    required String body,
    String? replyToId,
    List<String> mentions = const [],
  });

  /// Gives [reaction] to the message as the caller, in place of the one
  /// they gave before, if any: one of the six, or, where the chat's group
  /// has Rounds+, any one emoji, sent as the keyboard gave it (limits-1).
  ///
  /// Throws a `ChatFailure`: offline, notFound (gone already, or the
  /// caller can't see it), cancelled, or refused (a grey line, too many at
  /// once, or a text that isn't one emoji). An emoji where the chat's
  /// group has no Rounds+, as when it ended a moment ago, throws
  /// [ChatPlusOnly].
  Future<void> react(ChatRoom room, String messageId, ChatReaction reaction);

  /// Takes the caller's reaction to the message back; nothing happens
  /// when they gave none.
  ///
  /// Throws a `ChatFailure`: offline, notFound or refused.
  Future<void> takeBack(ChatRoom room, String messageId);

  /// Who reacted to the message and with what, oldest first: Who reacted.
  /// A blocked person's are never among them.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused.
  Future<List<ChatReactionBy>> whoReacted(ChatRoom room, String messageId);

  /// Deletes the caller's own text message, for everyone.
  ///
  /// Throws a `ChatFailure`: offline, notFound (gone already) or notYours.
  Future<void> delete(ChatRoom room, String messageId);

  /// Reports a friend's text message to the Rounds team. It is hidden for
  /// the caller from then on ([reportedMessageIds]); the sender isn't told.
  /// Reporting it again changes nothing.
  ///
  /// Throws a `ChatFailure`: offline, notFound (gone already) or
  /// notReportable (the caller's own, or a grey line).
  Future<void> report(ChatRoom room, String messageId);

  /// Mutes ([muted] true) or unmutes the caller's pushes for the room's
  /// chat, and returns the value saved. The bell's list still fills.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<bool> setMuted(ChatRoom room, {required bool muted});

  /// Marks the room's chat read now, and returns when the caller last
  /// read it before this, in UTC, or null if never: where the New line
  /// starts.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<DateTime?> markRead(ChatRoom room);

  /// The room's chat seen from outside, as the event page's Chat card
  /// shows it: the last message, how many are unread, and the mute and
  /// read state.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<ChatSummary> summary(ChatRoom room);

  /// Fires when the room's chat may have changed: a message posted in it,
  /// or a message deleted anywhere the caller can see (a delete carries
  /// only its id, so it can't be told apart by event). It also fires each
  /// time it joins, the first time and after a lost connection, since
  /// something may have changed while it was away.
  ///
  /// A change carries nothing: read again. It never fails; while it can't
  /// join it is quiet. Listen inside `WhileShown`.
  Stream<void> changes(ChatRoom room);

  /// Each reaction given, swapped or taken back on a message in the
  /// room's chat, as it happens, so the thread changes that one message
  /// in place. A taken-back reaction carries no event, so it may be for
  /// a message in another chat: the thread leaves out any for a message
  /// it doesn't hold.
  ///
  /// It never fails; while it can't join it is quiet, and [changes] says
  /// when it joins again, so the newest page is read again.
  Stream<ChatReactionChange> reactionChanges(ChatRoom room);
}

/// An emoji reaction the server refused because the chat's group has no
/// Rounds+ (RD105, limits-1): most often it ended while the hold menu was
/// open. The phone reads the group's limits again and says nothing: a
/// group is never told what it doesn't have.
class ChatPlusOnly extends ChatFailure {
  const ChatPlusOnly() : super(ChatFailureKind.refused);

  @override
  String toString() => 'ChatPlusOnly()';
}
