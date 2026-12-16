/// Why a call to make something from a chat message didn't go through
/// (Chat piece 4). Part A's server codes, agreed in Part G's note
/// (`docs/sprints/chat-4-part-g.md`).
enum ChatPlanProblem {
  /// No such message, it was deleted, the caller can't read its chat, or
  /// there's a block between the caller and its sender (RD072; RD001
  /// signed out).
  messageNotFound,

  /// It is a grey line, a card or another kind that isn't a person's text
  /// (RD073).
  notAMessage,

  /// A bring item or a cost from a crew chat's message, or an event or a
  /// poll for another group than the chat's (RD074).
  noEventHere,

  /// Split it on someone else's message (RD075).
  notYourMessage,

  /// What it says was made isn't there, wasn't made by the caller, is in
  /// another group or event, or was made over 10 minutes ago (RD076).
  madeNotFound,

  /// A line for it is already there (RD077).
  alreadyMarked,

  /// The event was cancelled (RD015).
  cancelled,

  /// The event's bring list is off (RD039).
  bringListOff,

  /// The bring list is full (RD044).
  tooManyItems,

  /// Too many writes just now (RD047).
  tooManyWrites,

  /// The item's text was refused (23514).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A call to make something from a chat message that didn't go through,
/// and why.
class ChatPlanFailure implements Exception {
  const ChatPlanFailure(this.problem);

  final ChatPlanProblem problem;

  @override
  String toString() => 'ChatPlanFailure(${problem.name})';
}

/// The problem a server error [code] stands for.
ChatPlanProblem chatPlanProblemForCode(String? code) => switch (code) {
  'RD072' || 'RD001' || '42501' => ChatPlanProblem.messageNotFound,
  'RD073' => ChatPlanProblem.notAMessage,
  'RD074' => ChatPlanProblem.noEventHere,
  'RD075' => ChatPlanProblem.notYourMessage,
  'RD076' => ChatPlanProblem.madeNotFound,
  'RD077' => ChatPlanProblem.alreadyMarked,
  'RD015' => ChatPlanProblem.cancelled,
  'RD039' => ChatPlanProblem.bringListOff,
  'RD044' => ChatPlanProblem.tooManyItems,
  'RD047' => ChatPlanProblem.tooManyWrites,
  '23514' => ChatPlanProblem.refused,
  _ => ChatPlanProblem.unreachable,
};
