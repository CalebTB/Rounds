import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// A day separator in the thread: "Today", `caption-strong` in
/// `text-subtle`, centred (MvpChat).
class ChatDayMark extends StatelessWidget {
  const ChatDayMark({super.key, required this.day});

  final String day;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      day,
      textAlign: TextAlign.center,
      style: AppTextStyles.captionStrong.copyWith(
        color: context.colors.textSubtle,
      ),
    ),
  );
}

/// The New line above the first unread message: "New" in `caption-strong`
/// `coral-ink`, with a 1px `coral` line on each side, `space-3` apart
/// (MvpChat). A screen reader hears "New messages".
class ChatNewMark extends StatelessWidget {
  const ChatNewMark({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final line = Expanded(child: Divider(height: 0, color: c.coral));
    return Semantics(
      label: words.chatNewLabel,
      excludeSemantics: true,
      child: Row(
        spacing: AppSpacing.space3,
        children: [
          line,
          Text(
            words.chatNew,
            style: AppTextStyles.captionStrong.copyWith(color: c.coralInk),
          ),
          line,
        ],
      ),
    );
  }
}

/// A grey line for a plan change: "Jordan moved the time to 5 PM",
/// `footnote` in `text-muted`, centred (MvpChat).
class ChatLineMark extends StatelessWidget {
  const ChatLineMark({super.key, required this.words});

  final String words;

  @override
  Widget build(BuildContext context) => Text(
    words,
    textAlign: TextAlign.center,
    style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
  );
}
