import '../chat/chat_room.dart';
import 'chat_poll.dart';

/// Polls in every chat (Chat piece 2, Builds 16 to 18): starting, reading,
/// voting and closing. Every write goes through a server function; the
/// phone writes no table.
///
/// Each call fails with a `ChatPollFailure`.
abstract interface class ChatPollRepository {
  /// Starts a poll in [room] (`start_chat_poll`): [question], its
  /// [choices] in order, and whether people can pick more than one
  /// ([many]). [clientId] makes a retried start return the same poll.
  /// Returns the poll's id; its message arrives in the chat.
  Future<String> start({
    required ChatRoom room,
    required String clientId,
    required String question,
    required List<String> choices,
    required bool many,
  });

  /// The poll with [pollId], its choices and every vote the caller can
  /// see.
  Future<ChatPoll> poll(String pollId);

  /// Votes for [choiceId], or takes the vote back when it is the
  /// caller's; in a one-pick poll a new pick moves the vote
  /// (`vote_in_chat_poll`). True when the caller now picks it.
  Future<bool> vote(String choiceId);

  /// Closes it, for whoever asked (`close_chat_poll`).
  Future<void> close(String pollId);

  /// Fires when a poll in [room], or a vote on one, may have changed:
  /// read it again.
  Stream<void> changes(ChatRoom room);
}
