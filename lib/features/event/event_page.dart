import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../photos/event/event_pages_layout.dart';
import '../poll/poll_section.dart';
import '../poll/poll_view.dart';
import 'bring_event_card.dart';
import 'bringing_anyone.dart';
import 'cancelled_banner.dart';
import 'event_chat_card.dart';
import 'event_costs_card.dart';
import 'event_details.dart';
import 'event_rsvp.dart';
import 'event_view.dart';
import 'santa_event_slot.dart';
import 'title_with_chip.dart';
import 'whos_coming_card.dart';

/// The event page's one scroll (MvpEvent): the title in `title-1`, the
/// details, then, for an event with Secret Santa on, its card
/// (MvpSantaEvent) once you're in or to the host (`SantaEventSlot`), above
/// Who's coming so it is seen (Sprint 16.6, decision 9). Then Who's
/// coming, your RSVP under it, with "Join Secret Santa?" inside it once
/// you've answered (`SantaQuestion`), "Bringing anyone?" under that while
/// you're going, opening and folding as Motion 5 has it (`Unfold`), then,
/// for an event with its bring list on, the Bring list card
/// (`BringEventCard`, Sprint 12), then the Chat card (`EventChatCard`),
/// then, while the event has a cost, the Costs card (`EventCostsCard`,
/// Sprint 10). MvpEvent's order: the RSVP, the Bring list, the Chat.
///
/// A cancelled event (MvpEventCancelled) has its title struck through in
/// `text-muted`, the banner saying who cancelled it under the details,
/// and "Who was coming" in place of Who's coming, with no RSVP: it can't
/// be answered. Its Bring list and Secret Santa cards go too: a cancelled
/// event's list is gone and a cancelled swap can't be set up or drawn
/// (RD015), and the board draws neither.
///
/// A date poll still open (MvpPoll, MvpPollHost) has the "Picking a day"
/// chip after its title, "Day not set yet" for its day line, and its
/// [poll] part (`PollSection`) in place of Who's coming and the RSVP:
/// those, "Bringing anyone?" and the Bring list and Secret Santa cards
/// never show on a poll. A poll cancelled before its pick has no day line and no Who was
/// coming: the banner says it is off (Sprint 7, decision 6).
///
/// The Chat card is on every one of them: an event, a cancelled one,
/// whose chat is read-only and still opens, and a poll, where no board
/// places it, so it sits where an event has it (Sprint 9). The Costs card
/// follows it on an event and a cancelled one, which keeps its costs
/// until they are settled (MvpEventCancelled); a poll has none.
///
/// With [landing], on the host's phone the moment their pick lands (Motion
/// 22 · Poll becomes the event), the page that showed the poll turns into
/// the event in place: the chip after the title fades out and keeps its
/// room, so nothing below it moves (`EventPageHeading`), the day line
/// takes the day (`TickIn`), and Who's coming, then the RSVP,
/// rise into place a `durationStagger` apart after `durationFast`
/// (`RiseIn`). The screen gives the plain crossfade instead with Reduce
/// Motion on, and on a friend's phone.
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
    this.poll,
    this.landing = false,
    this.opening = false,
    this.riseAfter = Duration.zero,
    this.top,
  });

  final EventView view;

  /// When the event has two pages (photos-1, `EventPages`), what the
  /// scroll starts with: their shared heading and the switch's room, in
  /// place of the page's own heading. Null for an event with Details
  /// alone, which looks as it always has.
  final EventPagesTop? top;

  /// The day and time line (`EventWhenWords`, or `PollWords.pollWhen`
  /// for a poll), or null for a poll cancelled with no day.
  final String? when;

  /// The poll's part, while it is a poll still open; null otherwise.
  final PollView? poll;
  final bool landing;
  final bool opening;
  final Duration riseAfter;

  @override
  Widget build(BuildContext context) {
    final cancelled = view.event.isCancelled;
    final poll = this.poll;
    Widget rising(int order, Widget child) =>
        RiseIn(order: order, after: riseAfter, play: opening, child: child);
    final top = this.top;
    final content = ContentMargins(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top == null)
            EventPageHeading(
              view: view,
              landing: landing,
              opening: opening,
              riseAfter: riseAfter,
            )
          else
            // The details sit `space-4` under the switch
            // (V2EventDetailsUpcoming), which keeps `space-3` itself.
            SizedBox(height: top.hasSwitch ? AppSpacing.space1 : 0),
          rising(2, EventDetails(view: view, when: when)),
          rising(
            3,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _body(poll, cancelled),
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: EventChatCard(eventId: view.event.id),
                ),
                EventCostsCard(
                  eventId: view.event.id,
                  costPerHeadCents: view.event.costPerHeadCents,
                  hosting: view.hosting,
                  hostName: view.host?.firstName,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    const under = EdgeInsets.only(bottom: AppSpacing.space6);
    return top == null
        ? ListView(padding: under, children: [content])
        // One box under the sliver that says what stays over the scroll,
        // so the page is all built even where the heading is taller than
        // the screen.
        : CustomScrollView(
            slivers: [
              top.stays,
              SliverPadding(
                padding: under,
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [top.room, content],
                  ),
                ),
              ),
            ],
          );
  }

  /// The poll's choices, or the event's own part. When the host's pick
  /// lands, the choices fade out over `durationFast` in place while Who's
  /// coming rises in after them (Motion 22, "the choices give way to
  /// Who's coming"): both are laid over each other from the top for that
  /// moment, so the page doesn't drop to a gap first.
  Widget _body(PollView? poll, bool cancelled) {
    final plan = MotionPlan.fade;
    return KeptSwitcher(
      duration: plan.duration,
      switchInCurve: plan.curve,
      switchOutCurve: plan.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(
        key: ValueKey(poll != null),
        child: poll != null ? PollSection(view: poll) : _eventBody(cancelled),
      ),
    );
  }

  /// Who's coming, your RSVP and what follows them: an event's own part.
  /// With [landing], each block rises in as Motion 22 has the choices give
  /// way to Who's coming.
  Widget _eventBody(bool cancelled) {
    Widget landed(int order, Widget child) => landing
        ? RiseIn(order: order, after: AppDurations.durationFast, child: child)
        : child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cancelled)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space4),
            child: CancelledBanner(view: view),
          ),
        // A poll cancelled before its pick had no answers to show.
        if (!view.event.hasNoDay)
          landed(
            1,
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (view.event.secretSanta && !cancelled)
                    SantaEventSlot(eventId: view.event.id),
                  WhosComingCard(view: view),
                ],
              ),
            ),
          ),
        if (!cancelled)
          landed(
            2,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space3),
                  child: EventRsvp(
                    eventId: view.event.id,
                    answer: view.myAnswer,
                    secretSanta: view.event.secretSanta,
                  ),
                ),
                Unfold(
                  open: view.youreGoing,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.space2),
                    child: BringingAnyone(
                      eventId: view.event.id,
                      guests: view.myGuests,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (view.event.bringListOn && !cancelled)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space3),
            child: BringEventCard(eventId: view.event.id),
          ),
      ],
    );
  }
}

/// The top of an event's page (MvpEvent): the title in `title-1`, struck
/// through in `text-muted` once the event is cancelled, with "Picking a
/// day" after it on its line while it is a poll (`TitleWithChip`). It
/// rises in first when the page opens from a card (Motion 14).
///
/// With [landing], once the host's pick lands (Motion 22), the chip fades
/// out in place and its room stays, so a long title keeps its lines and
/// nothing below it moves. Any other event has the whole line for its
/// title.
///
/// An event with two pages shows it once, above the switch, for both
/// (photos-1, `EventPages`). That is three copies taking turns, so whether
/// the room stays is told to each rather than remembered by it.
class EventPageHeading extends StatelessWidget {
  const EventPageHeading({
    super.key,
    required this.view,
    this.landing = false,
    this.opening = false,
    this.riseAfter = Duration.zero,
  });

  final EventView view;
  final bool landing;
  final bool opening;
  final Duration riseAfter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final event = view.event;
    // A one-word title wider than the screen shrinks to fit rather than
    // break (Sprint 1, decision 28). Its own node, so a screen reader hears
    // the title as the heading and the details apart from it.
    final title = Semantics(
      container: true,
      header: true,
      child: OneWordFits(
        event.title,
        style: event.isCancelled
            ? AppTextStyles.title1.copyWith(
                color: c.textMuted,
                decoration: TextDecoration.lineThrough,
                decorationColor: c.textMuted,
              )
            : AppTextStyles.title1.copyWith(color: c.text),
      ),
    );
    return RiseIn(
      order: 1,
      after: riseAfter,
      play: opening,
      // As wide as the page, so a short title alone stays at the start.
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space2,
            AppSpacing.space1,
            AppSpacing.space3,
          ),
          child: event.isPolling || landing
              ? TitleWithChip(
                  title: title,
                  chip: _PickingChip(shown: event.isPolling),
                )
              : title,
        ),
      ),
    );
  }
}

/// "Picking a day" after a poll's title (MvpPoll): the compact `pending`
/// chip. No longer [shown], it fades out over `durationFast` (Motion 22)
/// and leaves its room empty.
class _PickingChip extends StatelessWidget {
  const _PickingChip({required this.shown});

  final bool shown;

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).pollPickingChip;
    const plan = MotionPlan.fade;
    return KeptTween<double>(
      tween: Tween(end: shown ? 1 : 0),
      duration: plan.duration,
      curve: plan.curve,
      builder: (context, opacity, chip) => opacity == 0
          ? SizedBox(width: AppChip.widthOf(context, label, compact: true))
          : Opacity(opacity: opacity, child: chip),
      child: AppChip(label: label, tone: AppChipTone.pending, compact: true),
    );
  }
}
