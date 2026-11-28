import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_invite_button.dart';
import 'crew_layout.dart';
import 'held_place.dart';
import 'skeleton_pill.dart';

/// The Crew tab while its first load runs (Loading README, Skeleton): the
/// group card's shape, "Members" and skeleton rows, shown only once the
/// wait passes the quiet start. Screen readers hear "Loading" once.
///
/// It holds still: the pulse comes with Home's loading board in Sprint 2
/// (Sprint 1 note).
class CrewSkeleton extends StatelessWidget {
  const CrewSkeleton({super.key});

  /// Enough rows to fill a phone, so the list doesn't grow when it lands.
  static const _rows = 4;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: CrewWidth(
            child: Padding(
              padding: const EdgeInsets.only(
                top: AppSpacing.space3,
                bottom: AppSpacing.space6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const QuietStart(child: ExcludeSemantics(child: _Card())),
                  QuietStart(
                    child: ExcludeSemantics(
                      child: CrewSectionHeading(strings.crewMembersHeading),
                    ),
                  ),
                  const SkeletonList(rows: _rows),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The group card on its way, laid out as `GroupCard` lays out Crew's: the
/// letter tile's rounded square, the name's line and the member count's,
/// and Invite's pill, which goes under the words when they don't fit side
/// by side, as the real one does.
///
/// The words are held as wide as the count's longest wording, "Just you so
/// far", about as wide as a group name, and Invite at its own size, so the
/// card is as tall as the one that lands, at large text sizes too.
class _Card extends StatelessWidget {
  const _Card();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final words = IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SkeletonText(style: AppTextStyles.title2, widthFactor: 1),
          HeldPlace(
            over: SkeletonText(
              style: AppTextStyles.callout,
              widthFactor: ComponentAmounts.skeletonTitleWidths.first,
            ),
            child: Text(
              strings.crewMemberCount(1),
              style: AppTextStyles.callout,
            ),
          ),
        ],
      ),
    );
    return AppCard(
      kind: AppCardKind.hero,
      child: Row(
        spacing: AppSpacing.space4,
        children: [
          const SkeletonBlock(
            height: AppSizes.avatarLg,
            width: AppSizes.avatarLg,
            radius: AppRadii.radiusLg,
          ),
          Expanded(
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: AppSpacing.space4,
              overflowSpacing: AppSpacing.space2,
              overflowAlignment: OverflowBarAlignment.start,
              children: [
                words,
                const SkeletonPill(button: CrewInviteButton(onPressed: null)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
