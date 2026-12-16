import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/avatar/avatar_color.dart';
import '../../../core/widgets/icons/app_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'picture_parts.dart';

/// Plans from a message's picture (V2WhatsNew, card 3): a friend asks who's
/// doing snacks, you answer "I'll bring chips", and under your message the
/// suggestion Add to bring list, ringed in coral, beside Not now. The
/// event's chat, where a bring list is (Chat piece 6, V2ChatSuggest).
class PlansPicture extends StatelessWidget {
  const PlansPicture({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return WhatsNewPicture(
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: PictureFriendMessage(
            name: words.whatsNewPictureJordan,
            color: AvatarColor.plum,
            words: words.whatsNewPlansPictureAsk,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: PictureBubble(
            words: words.whatsNewPlansPictureAnswer,
            mine: true,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space1),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            // The suggestion row shrinks as one rather than spill, in case
            // its words come out wider than drawn.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: AppSpacing.space2,
                children: [
                  PictureRing(
                    corners: PicturePill.corners,
                    child: PicturePill(
                      words: words.chatPlanBring,
                      icon: AppIcons.plus,
                      ground: c.surface,
                      ink: c.text,
                      padding: const EdgeInsetsDirectional.only(
                        start: AppSpacing.space2,
                        end: AppSpacing.space3,
                      ),
                    ),
                  ),
                  PicturePill(
                    words: words.chatSuggestNotNow,
                    ground: c.fill,
                    ink: c.textMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
