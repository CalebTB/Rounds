import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/theme/whats_new_picture_amounts.dart';
import '../../../core/widgets/avatar/avatar_color.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../chat/chat_reaction.dart';
import '../../chat/chat_reaction_art.dart';
import 'picture_parts.dart';

/// React and reply's picture (V2WhatsNew, card 1): a friend's message with
/// the reaction row open above it, ringed in coral, and two reaction
/// badges under it, yours on `lavender`.
class ReactReplyPicture extends StatelessWidget {
  const ReactReplyPicture({super.key});

  /// The badges' counts, as drawn.
  static const _likes = 3;
  static const _hahas = 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return WhatsNewPicture(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsetsDirectional.only(
            start: WhatsNewPictureAmounts.besideFace,
          ),
          child: _ReactionRow(),
        ),
        PictureFriendMessage(
          name: words.whatsNewPictureJordan,
          color: AvatarColor.plum,
          words: words.whatsNewReactReplyPictureMessage,
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: WhatsNewPictureAmounts.besideFace,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              _Badge(
                reaction: ChatReaction.like,
                count: _likes,
                ground: c.lavender,
              ),
              _Badge(
                reaction: ChatReaction.haha,
                count: _hahas,
                ground: c.surface,
                edge: c.outline,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The hold menu's six reactions in a `surface` pill, ringed in coral.
class _ReactionRow extends StatelessWidget {
  const _ReactionRow();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PictureRing(
      corners: PicturePill.corners,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: PicturePill.corners,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space1),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: WhatsNewPictureAmounts.reactionGap,
            children: [
              for (final reaction in ChatReaction.values)
                ConstrainedBox(
                  constraints: const BoxConstraints.tightFor(
                    width: AppSizes.buttonSm,
                    height: AppSizes.buttonSm,
                  ),
                  child: Center(
                    child: ChatReactionArt(
                      reaction,
                      size: WhatsNewPictureAmounts.reactionArt,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A reaction badge under the message: the reaction and its count in
/// `caption-strong`, a pill at least `chip-sm` tall.
class _Badge extends StatelessWidget {
  const _Badge({
    required this.reaction,
    required this.count,
    required this.ground,
    this.edge,
  });

  final ChatReaction reaction;
  final int count;
  final Color ground;
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final line = edge;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ground,
        borderRadius: PicturePill.corners,
        border: line == null ? null : Border.all(color: line),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              ChatReactionArt(reaction, size: WhatsNewPictureAmounts.badgeArt),
              Text(
                '$count',
                style: AppTextStyles.captionStrong.copyWith(color: c.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
