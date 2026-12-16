import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/avatar/avatar_color.dart';
import '../../../core/widgets/icons/app_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'picture_parts.dart';

/// Nudge's picture (V2WhatsNew, card 4): the host's Still waiting on, with
/// people who haven't answered and Nudge all, ringed in coral (nudges-1,
/// V2NudgeWho).
class NudgePicture extends StatelessWidget {
  const NudgePicture({super.key});

  /// How many Nudge all reaches, as drawn.
  static const _waiting = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return WhatsNewPicture(
      centered: false,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space3,
      children: [
        Text(
          words.waitingTitle,
          style: AppTextStyles.headline.copyWith(color: c.text),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space2,
          children: [
            _Person(name: words.whatsNewPictureAlex, color: AvatarColor.sky),
            _Person(name: words.whatsNewPictureMorgan, color: AvatarColor.rose),
          ],
        ),
        PictureRing(
          corners: PicturePill.corners,
          child: PicturePill(
            words: words.nudgeAllButton(_waiting),
            icon: AppIcons.bell,
            ground: c.plum,
            ink: c.onPlum,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.space4,
            ),
          ),
        ),
      ],
    );
  }
}

/// Someone who hasn't answered: their face and their name in `footnote`.
class _Person extends StatelessWidget {
  const _Person({required this.name, required this.color});

  final String name;
  final AvatarColor color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpacing.space2,
    children: [
      PictureFace(name: name, color: color),
      Text(
        name,
        style: AppTextStyles.footnote.copyWith(color: context.colors.text),
      ),
    ],
  );
}
