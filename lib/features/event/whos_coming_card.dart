import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_switch.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../waiting/waiting_button.dart';
import 'coming_faces.dart';
import 'event_tab.dart';
import 'event_view.dart';
import 'guests_navigation.dart';

/// Who's coming (MvpEvent): a section card with the faces of those going
/// and the counts, "8 going · 1 maybe · 1 no reply". The faces lead and
/// the counts sit at the end of the row, or at its start with nobody
/// going; once the counts no longer fit
/// beside the faces, at a large text size or with many faces, they go
/// under them, at the start.
///
/// When you answer, your face joins and the counts tick (Motion 5,
/// `ComingFaces` and `TickIn`). Going counts the guests, and so does the
/// faces' "+N". The whole card opens the guest list (MvpGuests) in the
/// same tab, "See all" saying so beside the heading, so the heading row is
/// only as tall as its words (Sprint 16.6, decision 11).
/// A cancelled event's reads "Who was coming" (MvpEventCancelled), and
/// its See all opens the list to read.
///
/// A group event with guests counts its guests too: "6 going, 2 of them
/// guests · 1 no reply" (V2EventGuests, Sprint 17).
///
/// Its host sees "Waiting on 4" at the end of the faces' row while anyone
/// hasn't answered, paid or claimed something (V2NudgeEvent, nudges-1),
/// which opens Who hasn't; the counts then go under the faces. Never on a
/// cancelled event.
class WhosComingCard extends ConsumerWidget {
  const WhosComingCard({super.key, required this.view});

  final EventView view;

  static AvatarPerson _person(CrewMember member) => (
    name: member.firstName,
    color: AvatarColor.forPerson(member.id),
    photo: null,
    id: member.id,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    // A group event with guests says how many are guests (V2EventGuests).
    final counts = view.withGuestsOf != null && view.guestCount > 0
        ? strings.guestsOnCounts(
            view.goingCount,
            view.guestCount,
            view.maybeCount,
            view.noReplyCount,
          )
        : strings.eventCounts(
            view.goingCount,
            view.maybeCount,
            view.noReplyCount,
          );
    final me = view.me;
    final waiting = view.hosting && !view.event.isCancelled
        ? waitingCount(ref, view.event.id)
        : null;
    final faces = ComingFaces(
      you: me == null ? null : _person(me),
      youreGoing: view.youreGoing,
      others: [for (final member in view.othersGoing) _person(member)],
      guests: view.guestCount,
      semanticLabel: counts,
    );
    final countsLine = TickIn(
      value: counts,
      child: Text(
        counts,
        style: AppTextStyles.footnote.copyWith(color: c.textMuted),
      ),
    );
    return AppSectionCard(
      title: view.event.isCancelled
          ? strings.eventWhoWasComing
          : strings.eventWhosComing,
      linkLabel: strings.eventSeeAll,
      // Inside a one-off, its Guests tab (Sprint 17).
      onTap: EventTab.of(context) == EventTab.oneOff
          ? () => TabSwitch.of(context).open(AppRoutes.oneOffGuests)
          : () => openGuests(
              context,
              tabRoot: EventTab.of(context).root,
              eventId: view.event.id,
            ),
      child: waiting != null
          // The host's button takes the row's end (V2NudgeEvent).
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.space2,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.space3,
                  runSpacing: AppSpacing.space2,
                  children: [
                    faces,
                    WaitingButton(
                      eventId: view.event.id,
                      count: waiting,
                      tabRoot: EventTab.of(context).root,
                    ),
                  ],
                ),
                countsLine,
              ],
            )
          : Wrap(
              // The counts sit at the end beside faces, and at the start
              // with nobody going. They move as they tick, so the move
              // doesn't show.
              alignment: view.goingCount == 0
                  ? WrapAlignment.start
                  : WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: AppSpacing.space2,
              children: [faces, countsLine],
            ),
    );
  }
}
