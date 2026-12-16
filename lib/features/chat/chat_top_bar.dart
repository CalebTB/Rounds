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
///
/// A crew chat's (V2CrewChat, Chat piece 2) has "Crew" to go back to,
/// [title] "Crew chat" and under it, in `caption` and `text-muted`, the
/// group's name ([subtitle]).
class ChatTopBar extends StatelessWidget {
  const ChatTopBar({
    super.key,
    required this.eventTitle,
    required this.muted,
    required this.onBack,
    required this.onMute,
    this.title,
    this.subtitle,
  });

  /// What back goes to: the event's title, or "Crew" for a crew chat.
  final String? eventTitle;

  /// The title in the middle; "Chat" unless given.
  final String? title;

  /// The line under the title, or null for none.
  final String? subtitle;
  final bool muted;
  final VoidCallback onBack;

  /// Mutes or unmutes; null while it can't.
  final VoidCallback? onMute;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final parent = eventTitle;
    final middle = Semantics(
      header: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title ?? words.chatTitle,
            style: AppTextStyles.headline.copyWith(color: c.text),
          ),
          if (subtitle case final line?)
            Text(
              line,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: c.textMuted),
            ),
        ],
      ),
    );
    return ColoredBox(
      color: c.bg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.topBar),
            child: LayoutBuilder(
              builder: (context, bar) => Row(
                spacing: AppSpacing.space2,
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: parent == null
                          ? TopBarBackArrow(onBack: onBack)
                          : TopBarBack(
                              parent: parent,
                              onBack: onBack,
                              nameStyle: AppTextStyles.body,
                            ),
                    ),
                  ),
                  // A group's long name is cut rather than push the sides
                  // out: the middle takes up to half the row. It is held to
                  // that, not given a flex share, so the two sides still
                  // share what it leaves and it stays in the middle, the
                  // bell at the right edge, as in the event chat.
                  if (subtitle == null)
                    middle
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: bar.maxWidth / 2),
                      child: middle,
                    ),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppIconButton(
                        icon: muted ? AppIcons.bellOff : AppIcons.bell,
                        semanticLabel: muted
                            ? words.chatUnmute
                            : words.chatMute,
                        onPressed: onMute,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
