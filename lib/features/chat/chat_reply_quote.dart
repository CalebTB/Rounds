import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_quote.dart';
import 'chat_thread_controller.dart';

/// The small quote at the top of a sent reply (V2ChatReply): the original's
/// sender in `caption-strong` and its first line in `footnote`, two lines
/// at most, both `text`, on `lavender` in your bubble and `fill` in a
/// friend's, `radius-sm`, `space-1` by `space-2` inside. "You" when the
/// original is yours ([viewerId]). Tapping it glides to the original
/// ([onJump], Motion 41).
///
/// An original that's gone keeps the quote's place (V2ChatReplyGone):
/// "Message deleted" or "Message hidden" in italic `text-muted`, under the
/// sender's name when the thread still knows it, and tapping it does
/// nothing. While the original is being read, or couldn't be, nothing
/// shows.
class ChatReplyQuote extends ConsumerWidget {
  const ChatReplyQuote({
    super.key,
    required this.replyOf,
    required this.own,
    required this.viewerId,
    required this.nameOf,
    required this.onJump,
  });

  /// Which original the reply answers.
  final ChatReplyOf replyOf;

  /// Whether the reply is the signed-in person's own.
  final bool own;
  final String? viewerId;

  /// A sender's first name, by their id.
  final String Function(String personId) nameOf;

  /// Glides to the original, by its id.
  final ValueChanged<String> onJump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = AppLocalizations.of(context);
    final c = context.colors;
    final quote = ref.watch(chatQuoteProvider(replyOf));
    final originalId = replyOf.replyToId;
    final knownAuthor = originalId == null
        ? null
        : ref.watch(
            chatThreadProvider(replyOf.room).select(
              (state) => state.thread?.messages
                  .where((message) => message.id == originalId)
                  .firstOrNull
                  ?.authorId,
            ),
          );
    String? senderName(String? authorId) => authorId == null
        ? null
        : authorId == viewerId
        ? words.chatYou
        : nameOf(authorId);
    final nameStyle = AppTextStyles.captionStrong.copyWith(color: c.text);
    switch (quote) {
      case null:
        return const SizedBox.shrink();
      case final ChatQuoteShown shown:
        final original = shown.original;
        final firstLine = shown.lineIn(words);
        final name = senderName(original.authorId) ?? '';
        final yours =
            original.authorId != null && original.authorId == viewerId;
        return Semantics(
          button: true,
          label: yours ? words.chatQuoteGoToYours : words.chatQuoteGoTo(name),
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onJump(original.id),
            child: _box(c, [
              Text(name, style: nameStyle),
              Text(
                firstLine,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.footnote.copyWith(color: c.text),
              ),
            ]),
          ),
        );
      case ChatQuoteDeleted() || ChatQuoteHidden():
        final name = senderName(knownAuthor);
        return _box(c, [
          if (name != null) Text(name, style: nameStyle),
          Text(
            quote is ChatQuoteDeleted
                ? words.chatQuoteDeleted
                : words.chatQuoteHidden,
            style: AppTextStyles.footnote.copyWith(
              color: c.textMuted,
              fontStyle: FontStyle.italic,
            ),
          ),
        ]);
    }
  }

  Widget _box(AppColors c, List<Widget> lines) => DecoratedBox(
    decoration: BoxDecoration(
      color: own ? c.lavender : c.fill,
      borderRadius: BorderRadius.circular(AppRadii.radiusSm),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.space1,
        horizontal: AppSpacing.space2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines,
      ),
    ),
  );
}
