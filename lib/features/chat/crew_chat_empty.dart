import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_chat_faces.dart';

/// A crew chat with nothing in it yet (V2CrewChatEmpty): the group's
/// drifting faces (`CrewChatFaces`), "Say hi to The Usuals" in `title-2`,
/// one `callout` line in `text-muted` on who can read it, and, once the
/// headcount is built, "Ask who's free" (the board's With headcount
/// state). Centred, `space-3` apart, `space-4` at the sides; the heading
/// sits a further `space-2` under the faces.
///
/// With no [onAskWhosFree] the button is left out, as the board's Before
/// headcount state draws it, rather than shown doing nothing.
///
/// The line says what the chat keeps: "Messages clear after a year.", or
/// for a group whose messages are kept ([kept]) "Messages are kept."
/// (V2CrewChatKeptEmpty; limits-1, Builds 6).
class CrewChatEmpty extends StatelessWidget {
  const CrewChatEmpty({
    super.key,
    required this.groupName,
    required this.faces,
    this.onAskWhosFree,
    this.kept = false,
  });

  final String groupName;

  /// The group's people besides you, in the group's order.
  final List<AvatarPerson> faces;

  /// Opens Ask who's free (Chat piece 2, Part D), or null while there is
  /// nothing to open.
  final VoidCallback? onAskWhosFree;

  /// Whether the group's messages are kept, not cleared after a year.
  final bool kept;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final ask = onAskWhosFree;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space3,
        children: [
          if (faces.isNotEmpty) CrewChatFaces(people: faces),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space2),
            child: Semantics(
              header: true,
              child: WidestWordFits(
                child: Text(
                  words.crewChatSayHi(groupName),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.title2.copyWith(color: c.text),
                ),
              ),
            ),
          ),
          Text(
            kept ? words.limitsChatKeptEmpty : words.crewChatEmptyMessage,
            textAlign: TextAlign.center,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
          if (ask != null)
            AppButton(
              label: words.crewChatAskWhosFree,
              size: AppButtonSize.medium,
              tone: AppButtonTone.secondary,
              onPressed: ask,
            ),
        ],
      ),
    );
  }
}
