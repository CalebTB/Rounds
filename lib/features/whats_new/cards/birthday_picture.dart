import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/icons/app_icons.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'picture_parts.dart';

/// Birthday autopilot's picture (1.6.0's release prep, card 4): Home's card
/// for a friend's birthday two weeks out (V2BdayHome), with Sign the card
/// (V2BdayHomeLast) ringed in coral.
class BirthdayPicture extends StatelessWidget {
  const BirthdayPicture({super.key});

  /// How many weeks ahead the drawn birthday is, when a plan opens.
  static const _weeks = 2;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    return WhatsNewPicture(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.space3,
              children: [
                Row(
                  spacing: AppSpacing.space3,
                  children: [
                    const _GiftTile(),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            words.birthdayPlanWeeks(_weeks).toUpperCase(),
                            style: AppTextStyles.overline.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                          Text(
                            words.birthdayPlanTitle(words.whatsNewPicturePriya),
                            style: AppTextStyles.headline.copyWith(
                              color: c.text,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                PictureRing(
                  corners: PicturePill.corners,
                  child: PicturePill(
                    words: words.birthdaySignCard,
                    ground: c.plum,
                    ink: c.onPlum,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.space4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The gift in `coral-ink` on its `coral-tint` tile, as Home's birthday
/// card draws it, at the size the Crew chat picture draws its tile.
class _GiftTile extends StatelessWidget {
  const _GiftTile();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.coralTint,
        borderRadius: BorderRadius.circular(AppRadii.radiusSm),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints.tightFor(
          width: AppSizes.avatarMd,
          height: AppSizes.avatarMd,
        ),
        child: Center(
          child: AppIcon(
            AppIcons.gift,
            size: BirthdayPlanAmounts.homeCardIcon,
            color: c.coralInk,
          ),
        ),
      ),
    );
  }
}
