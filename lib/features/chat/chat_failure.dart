/// Why reading or writing a chat didn't work, in words a screen can say.
enum ChatFailureKind {
  /// No answer from the server: no connection, or the request failed on
  /// its way. A send waits or reads "Not sent. Tap to retry."
  offline,

  /// The caller can't use this chat: nobody is signed in (RD001), they
  /// aren't an active member of the group (RD006), or the grants refused
  /// the read (42501). The chat functions themselves report a non-member
  /// as RD007, [notFound], since they can't tell the two apart.
  notMember,

  /// No such event the caller can see (RD007), or no such message: deleted
  /// already, or from someone they blocked (RD027).
  notFound,

  /// The event is cancelled (RD015): posting is refused; reading works.
  cancelled,

  /// Deleting a message that isn't the caller's own text (RD028).
  notYours,

  /// Reporting the caller's own message, or a grey line (RD029).
  notReportable,

  /// The server refused it: a message empty once trimmed, too long, or
  /// with characters that can't be shown (23514), a client id used in
  /// another event (RD030), too many writes at once (RD047), a mention of
  /// someone outside the chat (RD063), a reaction to a grey line (RD064),
  /// or anything else.
  refused,

  /// A reply to a message that can't be answered (RD062): most often one
  /// deleted while the reply waited to send. The outbox sends it again
  /// without the reply (chat piece 1).
  replyGone,
}

/// A chat read or write that didn't work.
class ChatFailure implements Exception {
  const ChatFailure(this.kind);

  final ChatFailureKind kind;

  @override
  String toString() => 'ChatFailure(${kind.name})';
}

/// The failure a server error code means. The code is the SQLSTATE the
/// server raised, which PostgREST passes on as the error's code (the
/// `create_event_chat` migration's header lists them). Only the code is
/// read, never the message.
ChatFailureKind chatFailureKindForCode(String? code) => switch (code) {
  'RD001' || 'RD006' || '42501' => ChatFailureKind.notMember,
  'RD007' || 'RD027' => ChatFailureKind.notFound,
  'RD015' => ChatFailureKind.cancelled,
  'RD028' => ChatFailureKind.notYours,
  'RD029' => ChatFailureKind.notReportable,
  'RD062' => ChatFailureKind.replyGone,
  _ => ChatFailureKind.refused,
};
