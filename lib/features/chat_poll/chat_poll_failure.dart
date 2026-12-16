/// Why a chat poll call didn't go through (Chat piece 2). The server's
/// codes are in the `headcounts_and_chat_polls` migration's header.
enum ChatPollProblem {
  /// No such poll or choice, or the caller can't read its chat, or
  /// blocked whoever asked (RD066; RD006, RD007 for a chat they aren't
  /// in).
  notFound,

  /// It is closed (RD067).
  closed,

  /// Only whoever asked can close it (RD068).
  notAsker,

  /// Fewer than 2 choices, more than the most, or an empty one (RD069).
  badChoices,

  /// The event was cancelled, so its chat takes nothing new (RD015).
  cancelled,

  /// The question's or a choice's text was refused (23514).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A chat poll call that didn't go through, and why.
class ChatPollFailure implements Exception {
  const ChatPollFailure(this.problem);

  final ChatPollProblem problem;

  @override
  String toString() => 'ChatPollFailure(${problem.name})';
}

/// The problem a server error [code] stands for.
ChatPollProblem chatPollProblemForCode(String? code) => switch (code) {
  'RD066' ||
  'RD006' ||
  'RD007' ||
  'RD001' ||
  '42501' => ChatPollProblem.notFound,
  'RD067' => ChatPollProblem.closed,
  'RD068' => ChatPollProblem.notAsker,
  'RD069' => ChatPollProblem.badChoices,
  'RD015' => ChatPollProblem.cancelled,
  '23514' => ChatPollProblem.refused,
  _ => ChatPollProblem.unreachable,
};
