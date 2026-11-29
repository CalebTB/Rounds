import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/list_row/row_hairline.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'home_friends_line.dart';

/// Home on its first load, under the large title: the shape of a new
/// group's Home in `fill` blocks (Loading README, Skeleton), the group's
/// card, the Get started heading as a block, as on Crew and MvpHomeLoading,
/// and its two steps, each as tall as what replaces it.
///
/// The card holds the words it knows at their real size (`HeldPlace`), as
/// Crew's holds its count: "YOUR GROUP", and the tallest of the last lines
/// that can replace it, "Just you so far" and the friends-in line in each
/// of its shapes. The group's name is the one unknown, drawn as one
/// `title-2` line: where the name takes more lines, or sends the tile over
/// the words, the card that lands is taller. Otherwise it lands as tall,
/// or shorter where its last line is shorter than the tallest.
///
/// Home shows it while it loads for a group known to have no event yet;
/// otherwise the Up next card's (`UpNextSkeleton`).
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading
/// your plans" once, as MvpHomeLoading labels Home loading. Its blocks
/// pulse together, as MvpHomeLoading's do (`SkeletonPulse`).
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return QuietStart(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: AppLocalizations.of(context).homeLoadingLabel,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const _SkeletonCard(),
              AppSectionHeading.skeleton(
                AppLocalizations.of(context).homeNewGetStarted,
              ),
              const AppListGroup(
                children: [_SkeletonStep(index: 0), _SkeletonStep(index: 1)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The group card on its way, laid out as `GroupCard` lays out Home's: the
/// letter tile's rounded square, `space-4` before the words, or `space-4`
/// over them once their widest word would not fit beside it; "YOUR GROUP"
/// held under a block as wide as it; the name's line; then the last line.
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    final strings = AppLocalizations.of(context);
    return AppCard(
      kind: AppCardKind.hero,
      child: TextAndEnd(
        endLeads: true,
        endMaxShare: null,
        beside: AppSpacing.space4,
        underGap: AppSpacing.space4,
        end: const SkeletonBlock(
          height: AppSizes.avatarLg,
          width: AppSizes.avatarLg,
          radius: AppRadii.radiusLg,
        ),
        text: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            HeldPlace(
              over: const Align(
                alignment: AlignmentDirectional.topStart,
                child: SkeletonText(
                  style: AppTextStyles.overline,
                  widthFactor: 1,
                ),
              ),
              child: Text(
                strings.homeNewYourGroup.toUpperCase(),
                style: AppTextStyles.overline,
              ),
            ),
            SkeletonText(
              style: AppTextStyles.title2,
              widthFactor: titles.first,
            ),
            const _SkeletonCardLine(),
          ],
        ),
      ),
    );
  }
}

/// A step on its way, laid out like `StepRow`: its circle, a title line
/// and a note line, with `space-3` above and below.
class _SkeletonStep extends StatelessWidget {
  const _SkeletonStep({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        // At least as tall as the step's button target, which reaches into
        // the space above and below the words, as the real row.
        constraints: BoxConstraints(
          minHeight: math.max(AppSizes.rowMin, AppSizes.tapMin),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space3,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              const SkeletonBlock.circle(size: AppSizes.avatarSm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SkeletonText(
                      style: AppTextStyles.bodyStrong,
                      widthFactor: titles[index % titles.length],
                    ),
                    SkeletonText(
                      style: AppTextStyles.footnote,
                      widthFactor: details[index % details.length],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card's last line on its way. It is drawn as one `callout` line,
/// and holds every line that can replace it, so it is as tall as the
/// tallest and none pushes the steps down when it lands: "Just you so
/// far", and the friends-in line `space-1` under the name
/// (`HomeFriendsLine`) in each of its shapes, for a group of fewer than a
/// hundred.
///
/// Its shapes are each number of avatars the stack draws, with "1 friend
/// joined" to "4 friends joined", then the four with the "+N" circle, with
/// the count's widest wording of one digit and of two. Each is held, not
/// only the widest: words that don't fit beside a wider stack go under it
/// on fewer lines, so a narrower stack can make the taller line (four
/// friends on the smallest phone at 2x).
class _SkeletonCardLine extends StatelessWidget {
  const _SkeletonCardLine();

  /// The counts of friends whose lines differ in shape.
  static final _counts = [
    for (var count = 1; count <= AppAvatarStack.shown; count++) count,
    _widestOneDigit,
    _widestTwoDigits,
  ];

  /// The friend counts worded widest with one digit and with two, both
  /// past what the stack shows, so both draw the "+N" circle.
  static const _widestOneDigit = 9;
  static const _widestTwoDigits = 99;

  /// A friend, for the friends-in line's size: never shown.
  static CrewMember _friend(String name) => CrewMember(
    id: '',
    firstName: name,
    birthMonth: 3,
    birthDay: 9,
    role: CrewRole.member,
    joinedAt: DateTime(2000),
    joinOrder: 2,
  );

  @override
  Widget build(BuildContext context) {
    const details = ComponentAmounts.skeletonDetailWidths;
    final strings = AppLocalizations.of(context);
    final friend = _friend(strings.crewYou);
    return Stack(
      children: [
        SkeletonText(style: AppTextStyles.callout, widthFactor: details.last),
        HeldPlace(
          child: Text(strings.homeNewJustYou, style: AppTextStyles.callout),
        ),
        for (final count in _counts)
          HeldPlace(
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space1),
              child: HomeFriendsLine(friends: List.filled(count, friend)),
            ),
          ),
      ],
    );
  }
}
