import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../circles/crew_circles_skeleton.dart';
import 'crew_birthdays_skeleton.dart';
import 'crew_invite_button.dart';
import 'crew_group.dart';
import 'crew_chat_card_frame.dart';
import 'crew_member_row.dart';

/// The Crew tab while its first load runs (Loading README, Skeleton): the
/// group card's shape, the crew chat card's (`CrewChatCardSkeleton`, Chat
/// piece 2), the Birthdays strip's (`CrewBirthdaysSkeleton`),
/// the Circles section's (`CrewCirclesSkeleton`, Sprint 16.5), the
/// "Members" heading as a block, as MvpHomeLoading draws its headings,
/// and skeleton rows, shown only once the wait passes the quiet start.
/// Screen readers hear "Loading" once. A group of just you lands without
/// the crew chat, the strip and the circles, shorter than its skeleton: the skeleton holds the taller
/// shape.
///
/// Each row holds the size of a row (`CrewMemberRow`), with the chevron
/// that opens a profile (yours too, from Sprint 11), and "You", with the widest birthday a row can show: a day of two digits in each
/// month, worded in the phone's own order ("Birthday Mar 28" in the US,
/// "Birthday 28 Mar" in the UK), the tallest of the twelve. So it wraps
/// where any member's row wraps at large text sizes, and a row with a
/// narrower birthday lands as tall or shorter: at about 3.1x on an
/// everyday phone "Birthday Feb 11" lands 140 pt, against the 196 of
/// "Birthday Mar 12" and of the skeleton.
///
/// It can't know who owns the group. Where the owner's Owner chip goes
/// under their words, the owner's own row lands taller than its skeleton:
/// 132 pt against 96 on the smallest and an everyday phone at 2x; at about 3.1x 250 against 196 on the smallest
/// phone, and on an everyday phone with Bold Text, and 196 against 140 on
/// the largest.
///
/// Its blocks pulse together, as MvpHomeLoading's do (`SkeletonPulse`).
class CrewSkeleton extends StatelessWidget {
  const CrewSkeleton({super.key, this.circles = 0, this.groupName});

  /// How many circles the tab last showed for the group, held by the
  /// Circles section (`CrewCirclesSkeleton`).
  final int circles;

  /// The group's name, when the group selector's list has it already, so
  /// the crew chat card's line holds its "Say hi" (`CrewChatCardSkeleton`).
  final String? groupName;

  /// Enough rows to fill a phone, so the list doesn't grow when it lands.
  static const _rows = 4;

  /// A day of two digits that every month has.
  static const _twoDigitDay = 28;

  /// A held row's tap, so it keeps the chevron's room. Never shown.
  static void _opensNothing() {}

  /// You, as the first row lands, born on [month]'s 28th, for the rows'
  /// size: never shown.
  static CrewMember _sample(String you, int month) => CrewMember(
    id: '',
    firstName: you,
    birthMonth: month,
    birthDay: _twoDigitDay,
    role: CrewRole.member,
    joinedAt: DateTime(2000),
    joinOrder: 1,
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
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
                      child: CrewChatCardSkeleton(groupName: groupName),
                    ),
                  ),
                  const CrewBirthdaysSkeleton(),
                  CrewCirclesSkeleton(circles: circles),
                  QuietStart(
                    child: ExcludeSemantics(
                      child: AppSectionHeading.skeleton(
                        strings.crewMembersHeading,
                      ),
                    ),
                  ),
                  SkeletonList(
                    rows: _rows,
                    // Every month, as the widest month name differs by
                    // the phone's language and font.
                    holds: Stack(
                      children: [
                        for (
                          var month = DateTime.january;
                          month <= DateTime.monthsPerYear;
                          month++
                        )
                          CrewMemberRow(
                            member: _sample(strings.crewYou, month),
                            isYou: true,
                            onOpen: _opensNothing,
                          ),
                      ],
                    ),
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

/// The group card on its way, laid out as `GroupCard` lays out Crew's: the
/// letter tile's rounded square, the name's line and the member count's,
/// and Invite's pill, which goes under the words when they don't fit side
/// by side, as the real one does.
///
/// The words are held as wide as the count's longest wording, "Just you so
/// far", about as wide as a group name, and Invite at its own size. So the
/// card is as tall as one that lands with "Just you so far" and a name that
/// fits one line beside the tile, at every size. It can't know the name or
/// the count: a name that takes more lines, or whose widest word sends the
/// tile over the words (`GroupCard`), and a count worded on more or fewer
/// lines, land a different height. The Usuals with seven members lands at
/// 224 pt against 214 on the smallest phone at 2x, and at about 3.1x at 394
/// against 298 there and 314 against 298 on an everyday and the largest
/// phone; at the default text, and at 2x on all but the smallest phone, it
/// lands as tall.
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
