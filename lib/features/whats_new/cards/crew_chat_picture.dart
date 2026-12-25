import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/theme/whats_new_picture_amounts.dart';
import '../../../core/widgets/avatar/avatar_color.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/icons/app_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'picture_parts.dart';

/// Crew chat's picture (V2WhatsNewCard, card 2): the Crew tab's title, the
/// crew chat card ringed in coral with its last message and two unread,
/// and faces from the group under it.
class CrewChatPicture extends StatelessWidget {
  const CrewChatPicture({super.key});

  /// The unread count and the group's size, as drawn.
  static const _unread = 2;
  static const _people = 8;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return WhatsNewPicture(
      centered: false,
      spacing: AppSpacing.space3,
      children: [
        Text(
          words.tabCrew,
          style: AppTextStyles.title2.copyWith(color: c.text),
        ),
        PictureRing(
          corners: _Card.corners,
          child: _Card(
            last: words.whatsNewCrewChatPictureLast(words.whatsNewPictureSam),
            unread: _unread,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Row(
            spacing: AppSpacing.space2,
            children: [
              PictureFace(
                name: words.whatsNewPictureJordan,
                color: AvatarColor.plum,
              ),
              PictureFace(
                name: words.whatsNewPicturePriya,
                color: AvatarColor.sunny,
              ),
              PictureFace(
                name: words.whatsNewPictureSam,
                color: AvatarColor.mint,
              ),
              Flexible(
                child: Text(
                  words.whatsNewCrewChatPictureFaces(
                    _people,
                    words.whatsNewPictureGroup,
                  ),
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The drawn crew chat card: the plum tile with the speech bubble, "Crew
/// chat" over the last message, and the coral unread count.
class _Card extends StatelessWidget {
  const _Card({required this.last, required this.unread});

  final String last;
  final int unread;

  static const corners = BorderRadius.all(Radius.circular(AppRadii.radiusMd));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(color: c.surface, borderRadius: corners),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space3),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.plum,
                borderRadius: BorderRadius.circular(AppRadii.radiusSm),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints.tightFor(
                  width: AppSizes.avatarMd,
                  height: AppSizes.avatarMd,
                ),
                child: Center(
                  child: AppIcon(
                    AppIcons.chat,
                    size: WhatsNewPictureAmounts.tileIcon,
                    color: c.onPlum,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    words.crewChatTitle,
                    style: AppTextStyles.headline.copyWith(color: c.text),
                  ),
                  Text(
                    last,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: c.coral,
                borderRadius: PicturePill.corners,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: AppSizes.chipSm,
                  minHeight: AppSizes.chipSm,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space1,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(
                      '$unread',
                      style: AppTextStyles.captionStrong.copyWith(
                        color: c.onCoral,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
