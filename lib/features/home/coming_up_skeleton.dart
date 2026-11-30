import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/events_skeleton.dart';
import 'coming_up.dart';
import 'home_rsvp_choices.dart';

/// Coming up on its way, under the Up next card's skeleton
/// (MvpHomeLoading's second and third blocks): the heading as a block,
/// held with its See all at their real size, then a card's shape for
/// each of the [comingUpShown] events that can land, as the Events tab's
/// skeleton draws them (`EventCardSkeletonBody`). The board draws a third
/// row, the birthday's, which comes in Sprint 8.
///
/// Each holds the room of the choices of a card still waiting on your
/// answer, drawn empty: an answered one lands shorter. It shows nothing for its first 300 ms; screen readers skip it, as the
/// Up next skeleton says "Loading your plans" once for both.
class ComingUpSkeleton extends StatelessWidget {
  const ComingUpSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return QuietStart(
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeading.skeleton(
              strings.homeComingUp,
              linkLabel: strings.homeSeeAll,
            ),
            for (var i = 0; i < comingUpShown; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EventCardSkeletonBody(index: i),
                      // A card still waiting on your answer has its
                      // choices: their room is held, nothing drawn.
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space3),
                        child: HeldPlace(
                          child: HomeRsvpChoices(
                            picked: null,
                            onPicked: (_) {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
