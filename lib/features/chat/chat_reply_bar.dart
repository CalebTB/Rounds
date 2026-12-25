import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// The message a reply answers, as the reply bar names it: its id, whose
/// it is, and its first line.
@immutable
class ChatReplyTarget {
  const ChatReplyTarget({
    required this.messageId,
    required this.name,
    required this.yours,
    required this.firstLine,
  });

  final String messageId;

  /// The sender's first name.
  final String name;

  /// Whether the signed-in person wrote it.
  final bool yours;
  final String firstLine;

  @override
  bool operator ==(Object other) =>
      other is ChatReplyTarget &&
      other.messageId == messageId &&
      other.name == name &&
      other.yours == yours &&
      other.firstLine == firstLine;

  @override
  int get hashCode => Object.hash(messageId, name, yours, firstLine);
}

/// The reply bar over the message box (V2ChatReplying): the reply arrow in
/// `text-muted`, "Replying to Priya" in `caption-strong` over one line of
/// the original in `footnote` `text-muted`, and an X in `text-muted` that
/// takes the reply away ([onStop]); what was typed stays. `surface` with
/// an `outline` edge, `radius-md`.
class ChatReplyBar extends StatelessWidget {
  const ChatReplyBar({super.key, required this.target, required this.onStop});

  final ChatReplyTarget target;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.space3,
          AppSpacing.space2,
          AppSpacing.space2,
          AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            AppIcon(AppIcons.reply, color: c.textMuted, size: AppSizes.iconSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    target.yours
                        ? words.chatReplyingToYourself
                        : words.chatReplyingTo(target.name),
                    style: AppTextStyles.captionStrong.copyWith(color: c.text),
                  ),
                  Text(
                    target.firstLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: words.chatStopReplying,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onStop,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: AppSizes.tapMin,
                    minHeight: AppSizes.tapMin,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: AppIcon(
                      AppIcons.close,
                      color: c.textMuted,
                      size: AppSizes.iconSm,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
