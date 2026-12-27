import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_emoji_spot.dart';
import 'chat_hold_timing.dart';
import 'chat_reaction.dart';
import 'chat_reaction_art.dart';
import 'chat_reaction_words.dart';

/// The hold menu's reactions (V2ChatHold): a `surface` pill with
/// `shadow-float`, each of the six at `holdArt` in a `tap-min` target, the
/// one you gave ([mine]) on `lavender`.
///
/// Where the chat's group has Rounds+ ([more], limits-1 Builds 3) a
/// seventh spot ends the row (V2ReactMore, `ChatEmojiSpot`): a tap opens
/// the phone's emoji keyboard or picker ([onMore]), and while it is open
/// ([picking]) the spot is a slot waiting for an emoji (V2EmojiPick). The
/// six still work from there. An emoji you gave sits in that spot, lit
/// (V2EmojiYours), with or without Rounds+: tapping it takes it back.
/// Without Rounds+ and with no emoji of yours, the row is the six and
/// nothing says there could be more.
///
/// Offline ([enabled] false) the row reads at `offlineRowOpacity` and
/// does nothing; a screen reader hears each as dimmed.
///
/// As the menu opens ([opening], Motion 38) the row pops out of the bubble
/// from its [from] corner, and each spot follows the last by
/// `durationStagger` ([timing]). With [moves] false it is simply there,
/// for the menu's crossfade.
class ChatReactionRow extends StatelessWidget {
  const ChatReactionRow({
    super.key,
    required this.mine,
    required this.enabled,
    required this.onPick,
    required this.more,
    required this.picking,
    required this.onMore,
    required this.timing,
    required this.opening,
    required this.moves,
    required this.from,
    this.spotKey,
  });

  final ChatReaction? mine;
  final bool enabled;
  final ValueChanged<ChatReaction> onPick;

  /// Whether the row ends with the spot for any emoji.
  final bool more;

  /// Whether the phone's emoji keyboard or picker is open from that spot.
  final bool picking;
  final VoidCallback onMore;
  final ChatHoldTiming timing;
  final Animation<double> opening;
  final bool moves;

  /// The corner it grows from: the bubble's lower corner on the sender's
  /// side.
  final Alignment from;

  /// On the seventh spot, so an emoji picked can fly from it (Motion 74).
  final Key? spotKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final seventh = _seventh(words);
    final row = Semantics(
      container: true,
      explicitChildNodes: true,
      label: words.chatReactLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadii.radiusPill),
          ),
          boxShadow: context.shadows.shadowFloat,
        ),
        child: Padding(
          padding: const EdgeInsets.all(ChatReactionAmounts.rowInset),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: ChatReactionAmounts.rowInset,
            children: [
              for (final (index, reaction) in RoundsReaction.values.indexed)
                _pops(
                  timing.reaction(index),
                  _ReactionButton(
                    reaction: reaction,
                    picked: reaction == mine,
                    label: words.chatReactionName(reaction),
                    onTap: enabled ? () => onPick(reaction) : null,
                  ),
                ),
              if (seventh != null)
                _pops(
                  timing.reaction(RoundsReaction.values.length),
                  KeyedSubtree(key: spotKey, child: seventh),
                ),
            ],
          ),
        ),
      ),
    );
    final shown = enabled
        ? row
        : Opacity(
            opacity: ChatReactionAmounts.offlineRowOpacity,
            child: IgnorePointer(child: row),
          );
    // Narrower than its targets, on a phone smaller than any the boards
    // draw, the row shrinks to fit rather than run off the screen.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: from,
      child: _pops(timing.row, shown),
    );
  }

  /// The seventh spot: your own emoji, lit; or, with Rounds+, the way to
  /// any emoji. Null leaves the row at the six.
  Widget? _seventh(AppLocalizations words) {
    if (mine case final EmojiReaction yours) {
      return _ReactionButton(
        reaction: yours,
        picked: true,
        label: words.chatReactionName(yours),
        onTap: enabled ? () => onPick(yours) : null,
      );
    }
    if (!more) return null;
    return ChatEmojiSpot(
      open: picking,
      label: words.chatReactMoreLabel,
      openLabel: words.chatEmojiPickLabel,
      onTap: enabled ? onMore : null,
    );
  }

  /// [child] popping in over [interval] of the opening: from nothing to
  /// its size on `easePop`, fading in as it grows.
  Widget _pops(Interval interval, Widget child) {
    if (!moves) return child;
    return ScaleTransition(
      alignment: from,
      scale: opening.drive(
        CurveTween(
          curve: Interval(
            interval.begin,
            interval.end,
            curve: AppEasing.easePop,
          ),
        ),
      ),
      child: FadeTransition(
        opacity: opening.drive(CurveTween(curve: interval)),
        child: child,
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.reaction,
    required this.picked,
    required this.label,
    required this.onTap,
  });

  final ChatReaction reaction;
  final bool picked;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    selected: picked,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: picked ? context.colors.lavender : null,
        shape: BoxShape.circle,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.tapMin,
          minHeight: AppSizes.tapMin,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ChatReactionArt(reaction, size: ChatReactionAmounts.holdArt),
        ),
      ),
    ),
  );
}
