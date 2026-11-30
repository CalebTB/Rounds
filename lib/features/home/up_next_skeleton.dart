import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/answer_chip.dart';
import '../events/held_date_tile.dart';
import '../events/rsvp_response.dart';
import 'home_rsvp_choices.dart';
import 'up_next_footer.dart';

/// Home on its first load, under the large title, for a group that has
/// events or isn't known not to (MvpHomeLoading's first block): the Up
/// next card's shape in `fill` blocks, the large tile, three lines, and
/// under them who is going and the chip. Coming up's blocks are
/// `ComingUpSkeleton`'s; Balances' are left out with their section.
///
/// It holds the size of the tallest card that can land, but for its title
/// (`UpNextCardBody`): the widest tile; UP NEXT, at its real size; one
/// `title-2` line for the title and one `callout` line for the time and
/// place; and who is going in each shape, up to three faces and a
/// two-digit count, beside or over each of the four chips; and the room
/// of the choices of a card still waiting on your answer, drawn empty, as
/// the board draws no block for them. A title or a
/// place that takes more lines lands taller, and one that sends the tile
/// over the words; a card with nobody going, or an all-day one with no
/// place, lands shorter.
///
/// It shows nothing for its first 300 ms. Screen readers hear "Loading
/// your plans" once. Its blocks pulse together (`SkeletonPulse`).
class UpNextSkeleton extends StatelessWidget {
  const UpNextSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    const lines = ComponentAmounts.upNextSkeletonLineWidths;
    return QuietStart(
      child: Semantics(
        container: true,
        liveRegion: true,
        label: strings.homeLoadingLabel,
        child: ExcludeSemantics(
          child: AppCard(
            kind: AppCardKind.hero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.space4,
              children: [
                TextAndEnd(
                  endLeads: true,
                  endMaxShare: null,
                  beside: AppSpacing.space3,
                  underGap: AppSpacing.space3,
                  end: const HeldDateTile(size: DateTileSize.large),
                  text: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HeldPlace(
                        over: Align(
                          alignment: AlignmentDirectional.topStart,
                          child: SkeletonText(
                            style: AppTextStyles.overline,
                            widthFactor: lines[0],
                          ),
                        ),
                        child: Text(
                          strings.homeUpNext.toUpperCase(),
                          style: AppTextStyles.overline,
                        ),
                      ),
                      SkeletonText(
                        style: AppTextStyles.title2,
                        widthFactor: lines[1],
                      ),
                      SkeletonText(
                        style: AppTextStyles.callout,
                        widthFactor: lines[2],
                      ),
                    ],
                  ),
                ),
                const _SkeletonFooter(),
                // The choices of a card still waiting on your answer:
                // room held, nothing drawn, as MvpHomeLoading draws none.
                HeldPlace(
                  child: HomeRsvpChoices(picked: null, onPicked: (_) {}),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Who is going and the chip, on their way: two pills, held at the size of
/// the tallest footer that can land.
class _SkeletonFooter extends StatelessWidget {
  const _SkeletonFooter();

  /// Each number of faces the line draws, up to three, then counts of one
  /// digit and of two beside three faces.
  static const _counts = [1, 2, 3, 9, 99];

  /// Someone going, for the footer's size: never shown.
  static CrewMember _member(String name, int order) => CrewMember(
    id: '$order',
    firstName: name,
    birthMonth: 1,
    birthDay: 1,
    role: CrewRole.member,
    joinedAt: DateTime.utc(2000),
    joinOrder: order,
  );

  @override
  Widget build(BuildContext context) {
    final you = AppLocalizations.of(context).crewYou;
    return HeldPlace(
      over: const Stack(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: ComponentAmounts.upNextSkeletonGoingWidth,
              child: SkeletonBlock(
                height: AppSizes.avatarXs,
                radius: AppRadii.radiusPill,
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FractionallySizedBox(
              widthFactor: ComponentAmounts.upNextSkeletonChipWidth,
              child: SkeletonBlock(
                height: AppSizes.chipMd,
                radius: AppRadii.radiusPill,
              ),
            ),
          ),
        ],
      ),
      child: Stack(
        children: [
          for (final count in _counts)
            for (final answer in [null, ...RsvpResponse.values])
              UpNextFooter(
                going: [for (var i = 0; i < count; i++) _member(you, i)],
                count: count,
                chip: AnswerChip(answer: answer, compact: false),
              ),
        ],
      ),
    );
  }
}
