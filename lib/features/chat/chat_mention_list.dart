import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/rsvp_response.dart';
import 'chat_people.dart';

/// The people that lift over the message box when @ is typed
/// (V2ChatMention): each at least `row-min` tall, their face
/// (`avatar-sm`), their name in `body-strong` and their answer in
/// `footnote` `text-muted` (none in a crew chat, which has no event),
/// `border` between them, on `surface` with
/// `shadow-float` and `radius-md`. Picking one calls [onPick].
///
/// It is never taller than [maxHeight], and scrolls past it.
class ChatMentionList extends StatelessWidget {
  const ChatMentionList({
    super.key,
    required this.people,
    required this.maxHeight,
    required this.onPick,
  });

  /// Those that match what's typed; never empty.
  final List<ChatPerson> people;
  final double maxHeight;
  final ValueChanged<ChatPerson> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: words.chatMentionListLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          boxShadow: context.shadows.shadowFloat,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: people.length,
              separatorBuilder: (context, _) =>
                  Divider(height: 0, color: c.border),
              itemBuilder: (context, i) => _row(context, people[i], words),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, ChatPerson person, AppLocalizations words) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onPick(person),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.space2,
              horizontal: AppSpacing.space4,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                AppAvatar(
                  name: person.name,
                  color: person.color,
                  personId: person.id,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        person.name,
                        style: AppTextStyles.bodyStrong.copyWith(color: c.text),
                      ),
                      if (person.inEvent)
                        Text(
                          _answer(person.answer, words),
                          style: AppTextStyles.footnote.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _answer(RsvpResponse? answer, AppLocalizations words) =>
      switch (answer) {
        RsvpResponse.going => words.chatMentionGoing,
        RsvpResponse.maybe => words.chatMentionMaybe,
        RsvpResponse.no => words.chatMentionCantGo,
        null => words.chatMentionNoReply,
      };
}
