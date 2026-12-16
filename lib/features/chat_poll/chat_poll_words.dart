import '../../l10n/generated/app_localizations.dart';
import 'chat_poll.dart';

/// How a poll's card words its lines (V2PollCard), from the strings file.
extension ChatPollWords on AppLocalizations {
  /// Under the question: "Pick one", or "Pick any" when people can pick
  /// more than one.
  String chatPollHow(ChatPoll poll) =>
      poll.many ? chatPollPickAny : chatPollPickOne;

  /// Under a closed poll's choices: "Closed. Pumpkin won.", "Closed.
  /// Pumpkin and Apple tied." naming each choice that tied, or "Closed. No
  /// votes." (Decided).
  String chatPollResult(ChatPoll poll) => switch (poll.leaders) {
    [] => chatPollClosedNoVotes,
    [final only] => chatPollClosedWon(only.label),
    [...final first, final last] => chatPollClosedTied(
      chatPollListAnd(
        first.map((choice) => choice.label).reduce(chatPollListComma),
        last.label,
      ),
    ),
  };
}
