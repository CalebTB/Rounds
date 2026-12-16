import '../chat/chat_line.dart';

/// Making part of the plan from a chat message (Chat piece 4): Part A's
/// two server functions. What gets made otherwise goes through its own
/// repository as today (`create_event`, `create_poll`, money-1's split);
/// this only adds the bring item in one go, and writes the grey line.
///
/// Each call fails with a `ChatPlanFailure`.
abstract interface class ChatPlanRepository {
  /// Adds [label] to the bring list of the event whose chat holds
  /// [messageId] (`bring_from_message`). With [bringIt], also claims it
  /// for the caller and gives up their current claim on that event. Writes
  /// the `bring_added` line, all in one go. Returns the new item's id.
  Future<String> bringFromMessage({
    required String messageId,
    required String label,
    required bool bringIt,
  });

  /// Writes the grey line under [messageId] for what the caller has just
  /// made from it (`mark_made_from_message`): [made] is [ChatMade.cost],
  /// [ChatMade.event] or [ChatMade.poll], and [madeId] the cost's or the
  /// event's id. Returns the line's message id. Refused for a thing made
  /// over 10 minutes ago, or with a line already.
  Future<String> markMadeFromMessage({
    required String messageId,
    required ChatMade made,
    required String madeId,
  });
}
