import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'bringing_anyone.dart';
import 'cancelled_banner.dart';
import 'event_details.dart';
import 'event_rsvp.dart';
import 'event_view.dart';
import 'santa_event_card.dart';
import 'whos_coming_card.dart';

/// The event page's one scroll (MvpEvent): the title in `title-1`, the
/// details, Who's coming, your RSVP under it, "Bringing anyone?" under
/// that while you're going, opening and folding as Motion 5 has it
/// (`Unfold`), and, for an event with Secret Santa on, its card
/// (MvpSantaEvent). The Bring list, Chat and Costs come with their own
/// sprints.
///
/// A cancelled event (MvpEventCancelled) has its title struck through in
/// `text-muted`, the banner saying who cancelled it under the details,
/// and "Who was coming" in place of Who's coming, with no RSVP: it can't
/// be answered. Its Secret Santa card goes too: a cancelled swap can't be
/// set up or drawn (RD015), and the board draws none.
///
/// With [opening], as when it opens from an event card (Motion 14 · Card
/// to event page, "Title and details rise in, in order"), the title, the
/// details, and Who's coming with the RSVP rise in one after another, a
/// `durationStagger` apart, after [riseAfter] (`RiseIn`). Otherwise, and
/// with Reduce Motion on, it is in place at once.
class EventPage extends StatelessWidget {
  const EventPage({
    super.key,
    required this.view,
    required this.when,
    this.opening = false,
    this.riseAfter = Duration.zero,
  });

  final EventView view;

  /// The day and time line (`EventWhenWords`).
  final String when;
  final bool opening;
  final Duration riseAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cancelled = view.event.isCancelled;
    Widget rising(int order, Widget child) =>
        RiseIn(order: order, after: riseAfter, play: opening, child: child);
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              rising(
                1,
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space1,
                    AppSpacing.space2,
                    AppSpacing.space1,
                    AppSpacing.space3,
                  ),
                  // A one-word title wider than the screen shrinks to
                  // fit rather than break (Sprint 1, decision 28).
                  child: Semantics(
                    header: true,
                    child: OneWordFits(
                      view.event.title,
                      style: cancelled
                          ? AppTextStyles.title1.copyWith(
                              color: c.textMuted,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: c.textMuted,
                            )
                          : AppTextStyles.title1.copyWith(color: c.text),
                    ),
                  ),
                ),
              ),
              rising(2, EventDetails(view: view, when: when)),
              rising(
                3,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cancelled)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space4),
                        child: CancelledBanner(view: view),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.space4),
                      child: WhosComingCard(view: view),
                    ),
                    if (!cancelled)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space3),
                        child: EventRsvp(
                          eventId: view.event.id,
                          answer: view.myAnswer,
                        ),
                      ),
                    if (!cancelled)
                      Unfold(
                        open: view.youreGoing,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: AppSpacing.space2,
                          ),
                          child: BringingAnyone(
                            eventId: view.event.id,
                            guests: view.myGuests,
                          ),
                        ),
                      ),
                    if (view.event.secretSanta && !cancelled)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space3),
                        child: SantaEventCard(eventId: view.event.id),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
