import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_message_menu.dart';

/// One message's bubble (MvpChat): `body` text with `space-2` by `space-3`
/// padding and `radius-lg` corners. A friend's is `surface` with an
/// `outline` edge, yours `plum` with `on-plum` text. The last of a run
/// ([tail]) has its lower corner on the sender's side at `radius-xs`.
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
  }) : reported = false;

  const ChatBubble.reported({super.key, required this.tail})
    : body = null,
      own = false,
      reported = true;

  final String? body;
  final bool own;
  final bool tail;
  final bool reported;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const round = Radius.circular(AppRadii.radiusLg);
    final corner = tail ? const Radius.circular(AppRadii.radiusXs) : round;
    final shape = BorderRadius.only(
      topLeft: round,
      topRight: round,
      bottomLeft: own ? round : corner,
      bottomRight: own ? corner : round,
    );
    final text = body;
    // Its menu open, the bubble takes the boards' tint: `lavender` with
    // `text` for yours, `fill` with no edge for a friend's (MvpChatMenuOwn,
    // MvpChatMenu).
    final tapped = !reported && ChatMessageMenu.isShownOf(context);
    final edged = !own && !reported && !tapped;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: reported
            ? c.fill
            : own
            ? (tapped ? c.lavender : c.plum)
            : (tapped ? c.fill : c.surface),
        borderRadius: shape,
        border: edged ? Border.all(color: c.outline) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.space2,
          horizontal: AppSpacing.space3,
        ),
        child: text == null
            ? _reported(context, c)
            : Text(
                text,
                // A wrapped message hugs its longest line, so a two-line
                // bubble ends as close to its words as a one-line one does.
                textWidthBasis: TextWidthBasis.longestLine,
                style: AppTextStyles.body.copyWith(
                  color: own && !tapped ? c.onPlum : c.text,
                ),
              ),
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
