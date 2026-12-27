import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';

/// Where the locked messages of a crew chat start (V2CrewChatLocked;
/// limits-1, Builds 7): "Older messages are locked until Rounds+ is
/// renewed. They're deleted on Thu, Jan 14.", a plain grey line in
/// `footnote` and `text-muted`, centred, `space-6` in from the thread's
/// margins, above the oldest message there is to read. Only a group whose
/// Rounds+ ended has locked messages, so only it sees the line.
///
/// Tapping it opens Rounds+ ([onTap]); it is at least `tap-min` tall for
/// that, the words in its middle.
class ChatLockedLine extends StatelessWidget {
  const ChatLockedLine({super.key, required this.day, required this.onTap});

  /// The day the locked messages are deleted, on this phone's calendar.
  final DateTime day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = AppLocalizations.of(context).limitsChatLocked(day);
    return Semantics(
      button: true,
      label: words,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space6),
            child: Center(
              heightFactor: 1,
              child: Text(
                words,
                textAlign: TextAlign.center,
                style: AppTextStyles.footnote.copyWith(
                  color: context.colors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
