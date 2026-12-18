import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../money/money_words.dart';
import 'data/chip_in_repository.dart';

/// One person under Who's in (V2BdayChipIn): a `surface` tile with the
/// `outline` edge, `radius-md`, at least `row-min` tall, `space-2` by
/// `space-3` inside; their `avatar-sm` face, `space-3` before their name in
/// `body-strong` over what they put in, in `footnote` and `text-muted`,
/// each on one line ending in "…". Yours reads "You" (Motion 33). It sits
/// two per row in an `AppTileGrid`, which takes a row of its own once a
/// name's first letters no longer fit half the width, as a person tile's
/// name does.
class ChipInShareTile extends StatelessWidget {
  const ChipInShareTile({super.key, required this.share, required this.you});

  final ChipInShare share;

  /// Whether it is the signed-in person's.
  final bool you;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final name = you ? strings.chipInYou : share.name;
    final amount = strings.amount(share.amountCents);
    final nameRoom =
        MediaQuery.textScalerOf(
          context,
        ).scale(AppTextStyles.bodyStrong.fontSize!) *
        ComponentAmounts.personTileNameRoom;
    return Semantics(
      container: true,
      label: strings.chipInShareLabel(name, amount),
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.outline),
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space3,
                vertical: AppSpacing.space2,
              ),
              child: Row(
                spacing: AppSpacing.space3,
                children: [
                  AppAvatar(
                    name: share.name,
                    color: AvatarColor.forPerson(share.personId),
                    personId: share.personId,
                  ),
                  Expanded(
                    child: TileNameRoom(
                      room: nameRoom,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyStrong.copyWith(
                              color: c.text,
                            ),
                          ),
                          Text(
                            amount,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
