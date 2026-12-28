import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'chat_words.dart';

/// The notice under the top bar (MvpChat): "Chat clears 7 days after the
/// event" with the clock, a `caption` pill on `fill` in `text-muted`;
/// counting down once the event is over, on `sunny-tint` in `sunny-ink`
/// (MvpChatAfter), or in a chat kept a month for its last three days
/// (V2ChatClearsSoon), the colour fading over in `duration-fast` (Motion
/// 57). While the chat is muted, the "Muted" pill with the
/// bell-off sits beside it (MvpChatMuted). Centred, `space-2` apart,
/// `space-1` above and `space-2` below; at large text the pills go one
/// under the other and their words wrap.
///
/// [notice] is null while chat's limits load: only the Muted pill shows.
///
/// The crew chat of a group whose messages are kept says so with a tick in
/// the clock's place ([kept]; V2CrewChatKept, limits-1 Builds 6).
class ChatNoticeRow extends StatelessWidget {
  const ChatNoticeRow({
    super.key,
    required this.notice,
    required this.muted,
    this.kept = false,
  });

  final ChatNotice? notice;
  final bool muted;

  /// Whether the notice says the messages are kept, not when they clear.
  final bool kept;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shown = notice;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space4,
        AppSpacing.space1,
        AppSpacing.space4,
        AppSpacing.space2,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpacing.space2,
        runSpacing: AppSpacing.space2,
        children: [
          if (shown != null)
            _Pill(
              icon: kept ? AppIcons.check : AppIcons.clock,
              words: shown.words,
              ground: shown.countingDown ? c.sunnyTint : c.fill,
              ink: shown.countingDown ? c.sunnyInk : c.textMuted,
            ),
          if (muted)
            _Pill(
              icon: AppIcons.bellOff,
              words: AppLocalizations.of(context).chatMuted,
              ground: c.fill,
              ink: c.textMuted,
            ),
        ],
      ),
    );
  }
}

/// A pill, its colours fading over when they change.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.words,
    required this.ground,
    required this.ink,
  });

  final AppIcons icon;
  final String words;
  final Color ground;
  final Color ink;

  @override
  Widget build(BuildContext context) => _faded(
    ground,
    (ground) => _faded(ink, (ink) => _pill(ground: ground, ink: ink)),
  );

  static Widget _faded(Color color, Widget Function(Color color) build) =>
      KeptTween<Color?>(
        tween: ColorTween(end: color),
        duration: AppDurations.durationFast,
        curve: AppEasing.easeSettle,
        builder: (context, shown, _) => build(shown ?? color),
      );

  Widget _pill({required Color ground, required Color ink}) => DecoratedBox(
    decoration: BoxDecoration(
      color: ground,
      borderRadius: BorderRadius.circular(AppRadii.radiusPill),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.chipSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space1,
          children: [
            AppIcon(icon, color: ink, size: ComponentAmounts.chatNoticeIcon),
            Flexible(
              child: Text(
                words,
                style: AppTextStyles.caption.copyWith(color: ink),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
