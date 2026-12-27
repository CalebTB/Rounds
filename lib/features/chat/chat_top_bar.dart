import 'dart:math';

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
/// group's name ([subtitle]). With Rounds+ its magnifying glass sits
/// before the bell ([glass], V2SearchFromChat).
///
/// A chat a search result opened has "Search" to go back to, and an
/// event's then says whose chat it is in [subtitle] (V2SearchFoundEvent).
class ChatTopBar extends StatelessWidget {
  const ChatTopBar({
    super.key,
    required this.back,
    required this.muted,
    required this.onBack,
    required this.onMute,
    this.title,
    this.subtitle,
    this.glass,
  });

  /// What back goes to: the event's title, "Crew" for a crew chat, or
  /// "Search"; null while it isn't known.
  final String? back;

  /// The title in the middle; "Chat" unless given.
  final String? title;

  /// The line under the title, or null for none.
  final String? subtitle;
  final bool muted;
  final VoidCallback onBack;

  /// Mutes or unmutes; null while it can't.
  final VoidCallback? onMute;

  /// The magnifying glass before the bell, or null for none, which leaves
  /// no gap.
  final Widget? glass;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final parent = back;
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
              builder: (context, bar) {
                final bell = AppIconButton(
                  icon: muted ? AppIcons.bellOff : AppIcons.bell,
                  semanticLabel: muted ? words.chatUnmute : words.chatMute,
                  onPressed: onMute,
                );
                final buttons = switch (glass) {
                  null => bell,
                  final glass => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [glass, bell],
                  ),
                };
                // A crew chat's title, and a group's long name, are cut
                // rather than push the sides
                // out: the middle takes up to half the row. It is held to
                // that, not given a flex share, so the two sides still
                // share what it leaves and it stays in the middle, the
                // bell at the right edge, as in the event chat.
                const two = AppSizes.tapMin * 2;
                final half = bar.maxWidth / 2;
                final held = title != null || subtitle != null;
                final most = !held
                    ? double.infinity
                    : glass == null
                    ? half
                    : min(
                        half,
                        bar.maxWidth -
                            two -
                            AppSizes.tapMin -
                            AppSpacing.space2 * 2,
                      );
                final centred =
                    glass == null ||
                    _sideRoom(context, bar.maxWidth, most) >= two;
                return Row(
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
                    if (!held)
                      middle
                    else
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: most),
                        child: middle,
                      ),
                    // With two buttons and long words beside them the
                    // middle gives way, so neither is squeezed.
                    if (centred)
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: buttons,
                        ),
                      )
                    else
                      buttons,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  /// What each side gets with the title in the middle of a bar [width]
  /// wide, the title taking [most] at most.
  double _sideRoom(BuildContext context, double width, double most) {
    var middle = 0.0;
    for (final (words, style) in [
      (title ?? AppLocalizations.of(context).chatTitle, AppTextStyles.headline),
      (subtitle ?? '', AppTextStyles.caption),
    ]) {
      final painter = TextPainter(
        text: TextSpan(text: words, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      middle = max(middle, painter.width);
      painter.dispose();
    }
    return (width - min(middle, most)) / 2 - AppSpacing.space2;
  }
}
