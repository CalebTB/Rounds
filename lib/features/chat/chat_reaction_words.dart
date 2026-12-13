import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_reaction.dart';

/// How chat words its six reactions and their counts (V2ReactionPack,
/// V2ChatReactions, V2ChatWhoReacted), from the strings file.
extension ChatReactionWords on AppLocalizations {
  /// The reaction's name: "Like", "Love", "Dislike", "Ha ha", "Wow",
  /// "Question".
  String chatReactionName(ChatReaction reaction) => switch (reaction) {
    ChatReaction.like => chatReactionLike,
    ChatReaction.love => chatReactionLove,
    ChatReaction.dislike => chatReactionDislike,
    ChatReaction.haha => chatReactionHaha,
    ChatReaction.wow => chatReactionWow,
    ChatReaction.question => chatReactionQuestion,
  };

  /// A count as a badge shows it: "3", and "9+" past 9.
  String chatReactionCountShown(int count) =>
      count > ChatReactionAmounts.badgeCountMax
      ? chatReactionCountMore(ChatReactionAmounts.badgeCountMax)
      : chatReactionCount(count);

  /// What a screen reader hears for a badge or a filter: "Love, 2", or
  /// "Like, 3, including you" for the one [yours].
  String chatReactionBadge(
    ChatReaction reaction,
    int count, {
    required bool yours,
  }) => yours
      ? chatReactionBadgeLabelYours(chatReactionName(reaction), count)
      : chatReactionBadgeLabel(chatReactionName(reaction), count);
}
