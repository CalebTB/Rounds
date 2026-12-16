import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_bubble.dart';
import 'chat_rows.dart';

/// A friend's message on the left (MvpChat): their face, `avatar-sm`,
/// beside the last bubble of their run, and "Jordan · 6:05 PM" over the
/// first, the name in `caption-strong`. The bubble and its line take at
/// most `ComponentAmounts.chatBubbleMaxShare` of the row.
///
/// [wrap] puts the bubble in the message's menu; a reported message's
/// placeholder isn't wrapped.
///
/// A reply carries its [quote] in the bubble (V2ChatReply), and the
/// people it mentions show by name ([mentions], V2ChatMention). [swipe]
/// lets the whole row, face and all, be swiped to reply (Motion 40).
class ChatFriendMessage extends StatelessWidget {
  const ChatFriendMessage({
    super.key,
    required this.row,
    required this.name,
    required this.color,
    required this.time,
    required this.wrap,
    this.quote,
    this.mentions = const [],
    this.swipe = _asIs,
  });

  final ChatTextRow row;
  final String name;
  final AvatarColor color;

  /// When it was sent, on this phone's clock.
  final String time;
  final Widget Function(Widget bubble) wrap;
  final Widget? quote;

  /// The first names of the people it mentions.
  final List<String> mentions;
  final Widget Function(Widget message) swipe;

  static Widget _asIs(Widget message) => message;

  /// Stands in for the name while the line is made, so the name can be
  /// found again in the words. A private-use character, never typed.
  static const _nameMark = '\u{E000}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bubble = row.reported
        ? ChatBubble.reported(tail: row.endsRun)
        : wrap(
            ChatBubble(
              body: row.body,
              own: false,
              tail: row.endsRun,
              quote: quote,
              mentions: mentions,
            ),
          );
    return LayoutBuilder(
      builder: (context, constraints) => swipe(
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpacing.space2,
          children: [
            // Over the rest of a run, the face's room is kept, empty.
            Visibility(
              visible: row.endsRun,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: AppAvatar(
                name: name,
                color: color,
                personId: row.authorId,
              ),
            ),
            Flexible(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth:
                      constraints.maxWidth *
                      ComponentAmounts.chatBubbleMaxShare,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.space1 / 2,
                  children: [if (row.startsRun) _nameLine(context, c), bubble],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameLine(BuildContext context, AppColors c) {
    final words = AppLocalizations.of(context).chatFriendLine(_nameMark, time);
    final at = words.indexOf(_nameMark);
    final style = AppTextStyles.caption.copyWith(color: c.textMuted);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
      child: Text.rich(
        TextSpan(
          style: style,
          children: [
            TextSpan(text: words.substring(0, at)),
            TextSpan(
              text: name,
              style: AppTextStyles.captionStrong.copyWith(color: c.text),
            ),
            TextSpan(text: words.substring(at + _nameMark.length)),
          ],
        ),
      ),
    );
  }
}
