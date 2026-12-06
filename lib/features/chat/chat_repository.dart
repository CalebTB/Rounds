import 'chat_message.dart';
import 'chat_summary.dart';

export 'chat_failure.dart';

/// How many messages the chat reads at a time (Sprint 14.5): the thread
/// opens on the newest this many, and each scroll towards the top reads
/// this many older. Plenty to fill a screen; few enough that a thread of
/// thousands opens as fast as a short one.
const chatPageSize = 100;

/// Events' chats: the messages, the signed-in person's reports, mute and
/// read state, and the messages as they come. Only this knows
/// `event_messages`, `reports` and the chat's server functions (Sprint 9).
///
/// The access rules do the hiding: a person reads only their group's
/// chats, and never a message from someone they blocked. A message they
/// reported is still read, so the thread can say "You reported this
/// message" in its place ([reportedMessageIds]).
///
/// Every method throws a `ChatFailure` when it doesn't work, told apart by
/// the server's SQLSTATE alone; no answer at all is `offline`.
abstract interface class ChatRepository {
  /// The newest [limit] messages of the event's chat the caller can see that
  /// were sent before [before] (by sentAt, then id), oldest first. With no
  /// [before], the newest [limit]. Fewer than [limit] means there are no older.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused. An event the
  /// caller can't see reads as no messages.
  Future<List<ChatMessage>> messages(
    String eventId, {
    ChatMessage? before,
    int limit = chatPageSize,
  });

  /// The ids of every message the caller has reported and that still
  /// exists, in any chat.
  ///
  /// Throws a `ChatFailure`: offline, notMember or refused.
  Future<Set<String>> reportedMessageIds();

  /// Posts [body] in the event's chat as the caller, and returns the
  /// message as the server saved it, trimmed. [clientId] is the phone's own
  /// id for the send (`IdMaker`): sending again with the same one returns
  /// the first message and never posts twice.
  ///
  /// Throws a `ChatFailure`: offline (it may or may not have arrived; send
  /// again with the same [clientId]), notFound (no such event, or not the
  /// caller's group), cancelled, or refused (empty, too long, characters
  /// that can't be shown, or a [clientId] used in another event).
  Future<ChatMessage> send({
    required String eventId,
    required String clientId,
    required String body,
  });

  /// Deletes the caller's own text message, for everyone.
  ///
  /// Throws a `ChatFailure`: offline, notFound (gone already) or notYours.
  Future<void> delete(String messageId);

  /// Reports a friend's text message to the Rounds team. It is hidden for
  /// the caller from then on ([reportedMessageIds]); the sender isn't told.
  /// Reporting it again changes nothing.
  ///
  /// Throws a `ChatFailure`: offline, notFound (gone already) or
  /// notReportable (the caller's own, or a grey line).
  Future<void> report(String messageId);

  /// Mutes ([muted] true) or unmutes the caller's pushes for the event's
  /// chat, and returns the value saved. The bell's list still fills.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<bool> setMuted(String eventId, {required bool muted});

  /// Marks the event's chat read now, and returns when the caller last
  /// read it before this, in UTC, or null if never: where the New line
  /// starts.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<DateTime?> markRead(String eventId);

  /// The event page's Chat card: the last message, how many are unread,
  /// and the mute and read state.
  ///
  /// Throws a `ChatFailure`: offline or notFound.
  Future<ChatSummary> summary(String eventId);

  /// Fires when the event's chat may have changed: a message posted in it,
  /// or a message deleted anywhere the caller can see (a delete carries
  /// only its id, so it can't be told apart by event). It also fires each
  /// time it joins, the first time and after a lost connection, since
  /// something may have changed while it was away.
  ///
  /// A change carries nothing: read again. It never fails; while it can't
  /// join it is quiet. Listen inside `WhileShown`.
  Stream<void> changes(String eventId);
}
