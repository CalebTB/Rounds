import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/top_bar/top_bar_back.dart';
import '../../core/widgets/top_bar/top_bar_back_arrow.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Event chat's top bar (MvpChat): back, with the event's title in
/// `body`, on the left; "Chat" in `headline` in the middle; the mute bell
/// on the right. The two sides share what "Chat" leaves, so it stays in
/// the middle; a title that wouldn't fit leaves the chevron alone (TopBar
/// README). Until the event has loaded, the chevron shows alone.
///
/// The bell is `bell` while pushes are on and `bell-off` while the chat is
/// muted (MvpChatMuted), off until the chat has loaded.
class ChatTopBar extends StatelessWidget {
  const ChatTopBar({
    super.key,
    required this.eventTitle,
    required this.muted,
    required this.onBack,
    required this.onMute,
  });

  final String? eventTitle;
  final bool muted;
  final VoidCallback onBack;

  /// Mutes or unmutes; null while it can't.
  final VoidCallback? onMute;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final title = eventTitle;
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBar),
            child: Row(
              spacing: AppSpacing.space2,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: title == null
                        ? TopBarBackArrow(onBack: onBack)
                        : TopBarBack(
                            parent: title,
                            onBack: onBack,
                            nameStyle: AppTextStyles.body,
                          ),
                  ),
                ),
                Semantics(
                  header: true,
                  child: Text(
                    words.chatTitle,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: AppIconButton(
                      icon: muted ? AppIcons.bellOff : AppIcons.bell,
                      semanticLabel: muted ? words.chatUnmute : words.chatMute,
                      onPressed: onMute,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
