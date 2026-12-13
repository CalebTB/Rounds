import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_mention_draft.dart';

/// One message's bubble (MvpChat): `body` text with `space-2` by `space-3`
/// padding and `radius-lg` corners. A friend's is `surface` with an
/// `outline` edge, yours `plum` with `on-plum` text. The last of a run
/// ([tail]) has its lower corner on the sender's side at `radius-xs`.
///
/// A [lifted] bubble is the held message's copy in the hold menu
/// (V2ChatHold, V2ChatHoldOwn): a friend's loses its edge, and either
/// takes `shadow-float`.
///
/// A reply carries its [quote] over its words (V2ChatReply), as wide as
/// the bubble. The names of the people it mentions ([mentions]) show
/// after their @ in `body-strong`, `coral-ink` in a friend's bubble and
/// `on-plum` in yours (V2ChatMention).
///
/// [ChatBubble.reported] is a message you reported, in its place:
/// "You reported this message" with the flag, `callout` in `text-muted`
/// on `fill` (MvpChatReported).
class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required String this.body,
    required this.own,
    required this.tail,
    this.lifted = false,
    this.quote,
    this.mentions = const [],
  }) : reported = false;

  const ChatBubble.reported({super.key, required this.tail})
    : body = null,
      own = false,
      lifted = false,
      quote = null,
      mentions = const [],
      reported = true;

  final String? body;
  final bool own;
  final bool tail;
  final bool reported;
  final bool lifted;
  final Widget? quote;

  /// The first names of the people the message mentions.
  final List<String> mentions;

  /// A bubble's corners: `radius-lg`, the lower one on the sender's side
  /// at `radius-xs` when it ends its run.
  static BorderRadius shapeOf({required bool own, required bool tail}) {
    const round = Radius.circular(AppRadii.radiusLg);
    final corner = tail ? const Radius.circular(AppRadii.radiusXs) : round;
    return BorderRadius.only(
      topLeft: round,
      topRight: round,
      bottomLeft: own ? round : corner,
      bottomRight: own ? corner : round,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = shapeOf(own: own, tail: tail);
    final text = body;
    final edged = !own && !reported && !lifted;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: reported
            ? c.fill
            : own
            ? c.plum
            : c.surface,
        borderRadius: shape,
        border: edged ? Border.all(color: c.outline) : null,
        boxShadow: lifted ? context.shadows.shadowFloat : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.space2,
          horizontal: AppSpacing.space3,
        ),
        child: text == null ? _reported(context, c) : _words(text, c),
      ),
    );
  }

  Widget _words(String text, AppColors c) {
    final style = AppTextStyles.body.copyWith(color: own ? c.onPlum : c.text);
    final named = AppTextStyles.bodyStrong.copyWith(
      color: own ? c.onPlum : c.coralInk,
    );
    final ranges = chatMentionRanges(text, mentions);
    final spans = <TextSpan>[];
    var at = 0;
    for (final range in ranges) {
      spans
        ..add(TextSpan(text: text.substring(at, range.start)))
        ..add(
          TextSpan(text: text.substring(range.start, range.end), style: named),
        );
      at = range.end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    // A wrapped message hugs its longest line, so a two-line bubble ends as
    // close to its words as a one-line one does.
    final words = ranges.isEmpty
        ? Text(text, textWidthBasis: TextWidthBasis.longestLine, style: style)
        : Text.rich(
            TextSpan(style: style, children: spans),
            textWidthBasis: TextWidthBasis.longestLine,
          );
    final quoted = quote;
    if (quoted == null) return words;
    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space1,
        children: [quoted, words],
      ),
    );
  }

  Widget _reported(BuildContext context, AppColors c) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.space2,
    children: [
      AppIcon(
        AppIcons.flag,
        color: c.textMuted,
        size: ComponentAmounts.chatReportedIcon,
      ),
      // At the largest text in a small phone's bubble, "reported" is wider
      // than the room: the words shrink rather than break.
      Flexible(
        child: WidestWordFits(
          child: Text(
            AppLocalizations.of(context).chatReportedMessage,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
        ),
      ),
    ],
  );
}
