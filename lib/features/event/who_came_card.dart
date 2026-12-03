import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'event_view.dart';
import 'past_event_words.dart';

/// Who came, on a past event's page (MvpEventPast): a section card with
/// the faces of everyone who said Going, yours first, up to four and "+N"
/// for the rest and their guests, at `avatar-sm`, then "You, Sam, Jordan,
/// Priya and 4 more" in `footnote` and `text-muted`, `space-3` after them.
/// The names go under the faces once a word of them wouldn't fit beside
/// them (`TextAndEnd`). With nobody, the line says so and there are no
/// faces.
///
/// It isn't tapped: a past event has no guest list to open.
class WhoCameCard extends StatelessWidget {
  const WhoCameCard({super.key, required this.view});

  final EventView view;

  static AvatarPerson _person(CrewMember member) => (
    name: member.firstName,
    color: AvatarColor.forJoinOrder(member.joinOrder),
    photo: null,
    id: member.id,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final me = view.me;
    final came = [if (view.youreGoing && me != null) me, ...view.othersGoing];
    final names = strings.pastEventCame([
      for (final member in came)
        member == me ? strings.crewYou : member.firstName,
    ], guests: view.guestCount);
    final line = Text(
      names ?? strings.pastEventNobodyCame,
      style: AppTextStyles.footnote.copyWith(color: c.textMuted),
    );
    return AppSectionCard(
      title: strings.pastEventWhoCame,
      child: came.isEmpty
          ? line
          : TextAndEnd(
              endLeads: true,
              endMaxShare: null,
              beside: AppSpacing.space3,
              underGap: AppSpacing.space2,
              text: line,
              end: AppAvatarStack(
                semanticLabel: strings.eventsPastWent(view.goingCount),
                faceless: view.guestCount,
                people: [for (final member in came) _person(member)],
              ),
            ),
    );
  }
}
