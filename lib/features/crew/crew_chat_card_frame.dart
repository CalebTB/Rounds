import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../tour/tour_anchor.dart';

/// The crew chat card's shape (V2CrewChatCard), shared by the card and its
/// skeleton so nothing moves when it lands: on `surface` with the
/// `outline` edge, `radius-lg`, `space-3` by `space-4` inside, `space-3`
/// under the group's card; [tile] on the left, then [heading] over [line],
/// the line at least `chip-sm` tall so the count's pill never makes the
/// card grow as it pops in. With [onTap] the whole card presses.
class CrewChatCardFrame extends StatelessWidget {
  const CrewChatCardFrame({
    super.key,
    required this.tile,
    required this.heading,
    required this.line,
    this.onTap,
  });

  final Widget tile;
  final Widget heading;
  final Widget line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusLg),
        border: Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.space3,
          horizontal: AppSpacing.space4,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            tile,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  heading,
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.chipSm,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      heightFactor: 1,
                      child: line,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final tap = onTap;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space3),
      // The live card, which opens the chat, is the tour's Crew chat stop
      // (tour-1); its skeleton isn't.
      child: tap == null
          ? card
          : TourAnchor(
              id: TourAnchorId.crewChat,
              child: Pressable(onTap: tap, child: card),
            ),
    );
  }
}

/// The crew chat card while the Crew tab's first load runs: its shape
/// (`CrewChatCardFrame`) with the tile as a block, and the heading and
/// the line as skeleton lines of their styles.
///
/// With the group's [groupName] known already (the group selector's list),
/// the line holds the place of "Say hi to The Usuals", so it wraps where
/// an empty chat's card does. A chat with messages lands with one line,
/// which at large text sizes is shorter than a "Say hi" that wraps.
class CrewChatCardSkeleton extends StatelessWidget {
  const CrewChatCardSkeleton({super.key, this.groupName});

  final String? groupName;

  @override
  Widget build(BuildContext context) {
    final name = groupName;
    final line = SkeletonText(
      style: AppTextStyles.footnote,
      widthFactor: ComponentAmounts.skeletonDetailWidths.last,
    );
    return CrewChatCardFrame(
      tile: const SkeletonBlock(
        height: AppSizes.avatarMd,
        width: AppSizes.avatarMd,
        radius: AppRadii.radiusMd,
      ),
      heading: SkeletonText(
        style: AppTextStyles.bodyStrong,
        widthFactor: ComponentAmounts.skeletonTitleWidths.last,
      ),
      line: name == null
          ? line
          : HeldPlace(
              over: Align(
                alignment: AlignmentDirectional.topStart,
                child: line,
              ),
              child: Text(
                AppLocalizations.of(context).crewChatSayHi(name),
                style: AppTextStyles.footnote,
              ),
            ),
    );
  }
}
