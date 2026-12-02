import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_rows.dart';

/// The line under your own message (Motion 21): its time, "Waiting to
/// send" with the clock, both `caption` in `text-muted`; or "Not sent.
/// Tap to retry." with the alert, `caption-strong` in `danger`, which
/// sends it again ([onRetry]) (MvpChatOffline, MvpChatFailed).
class ChatOwnStatusLine extends StatelessWidget {
  const ChatOwnStatusLine({
    super.key,
    required this.status,
    required this.time,
    this.onRetry,
  });

  final ChatOwnStatus status;
  final String time;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final muted = AppTextStyles.caption.copyWith(color: c.textMuted);
    final line = switch (status) {
      ChatOwnStatus.time => Text(time, style: muted),
      ChatOwnStatus.waiting => _withIcon(
        AppIcons.clock,
        c.textMuted,
        Text(words.chatWaiting, style: muted),
      ),
      ChatOwnStatus.failed => _withIcon(
        AppIcons.alert,
        c.danger,
        Text(
          words.chatNotSent,
          style: AppTextStyles.captionStrong.copyWith(color: c.danger),
        ),
      ),
    };
    final padded = Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
      child: line,
    );
    if (status != ChatOwnStatus.failed) return padded;
    return TapSlop(
      child: Pressable(
        onTap: onRetry,
        semanticLabel: words.chatNotSent,
        child: ExcludeSemantics(child: padded),
      ),
    );
  }

  static Widget _withIcon(AppIcons icon, Color color, Widget text) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.space1,
    children: [
      AppIcon(icon, color: color, size: ComponentAmounts.chatStatusIcon),
      Flexible(child: text),
    ],
  );
}
