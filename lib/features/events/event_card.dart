import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../photos/cover/event_cover_card.dart';
import 'answer_chip.dart';
import 'event_summary.dart';
import 'event_words.dart';
import 'poll_card_body.dart';
import 'poll_swap.dart';

/// One upcoming event on the Events tab (MvpEvents; Card README, Event
/// card): a standard card that opens the event, holding [EventCardBody].
/// A screen reader hears it as one button: the day, the title, the
/// details and your answer.
///
/// A date poll with no day yet holds `PollCardBody` instead, with its "?"
/// tile and Vote, at the top of Upcoming (Sprint 7, decision 2); once its
/// host picks the day, the card crossfades to the event's (`PollSwap`).
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.going,
    required this.upNext,
    required this.onOpen,
    this.cancelledLine,
  });

  final EventSummary summary;

  /// Today on this phone's calendar, for the tile's label.
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// How many are going, guests included (`goingHeadcount`).
  final int going;

  /// Whether it is the soonest event, the one coral tile on the screen.
  final bool upNext;
  final VoidCallback onOpen;

  /// For a cancelled event, who cancelled it ("Cancelled by Sam",
  /// `eventCancelledLine`), in place of its details.
  final String? cancelledLine;

  @override
  Widget build(BuildContext context) {
    final polling = summary.event.hasNoDay;
    return MergeSemantics(
      child: AppCard(
        onTap: onOpen,
        child: PollSwap(
          polling: polling,
          child: polling
              ? PollCardBody(summary: summary, zone: zone)
              : EventCardBody(
                  summary: summary,
                  today: today,
                  zone: zone,
                  going: going,
                  upNext: upNext,
                  cancelledLine: cancelledLine,
                ),
        ),
      ),
    );
  }
}

/// What an Events tab card holds (MvpEvents): the standard date tile, the
/// title in `body-strong`, the details line in `footnote` and `text-muted`
/// ("5 PM · Jordan's place · 8 going", each part left out when empty), and
/// the compact chip with your answer or Reply, `space-3` apart.
///
/// The title and the details keep to one line each and end in "…" when
/// longer (Card README, "Names truncate with an ellipsis on one line";
/// `OneLineText`). When the chip would take more than half the width, or
/// their widest word wouldn't fit beside it, the chip goes under the
/// words; when their widest word wouldn't fit beside the tile, the tile
/// goes over them (`TextAndEnd`). So a long name ends in "…" beside both,
/// and only a word wider than the whole card is cut inside itself.
///
/// The tile is coral for the soonest event ([upNext]), `coral-tint` for one
/// waiting on your answer, and `bg` for one you've answered (DateTile
/// README).
///
/// One with a cover has it small at the row's end, after the chip
/// (V2EventsCovers, `EventCoverRow`).
///
/// Only for an event with a day: a date poll's card is `PollCardBody`.
///
/// A cancelled event stays (MvpEvents' Trivia night): its tile in the Past
/// tone, its title struck through in `text-muted`, [cancelledLine] in
/// place of the details, and a Cancelled chip in place of your answer.
class EventCardBody extends StatelessWidget {
  const EventCardBody({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.going,
    required this.upNext,
    this.cancelledLine,
    this.chip,
  });

  final EventSummary summary;
  final CalendarDay today;
  final PhoneTimeZone zone;
  final int going;
  final bool upNext;
  final String? cancelledLine;

  /// In place of the answer's chip, as Home's cards give one that opens
  /// the choices again; a cancelled event keeps its Cancelled chip.
  final Widget? chip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = summary.event;
    final day = event.datedStart.dayIn(zone);
    final cancelled = event.isCancelled;
    final details = cancelled
        ? cancelledLine
        : eventCardDetails(
            strings,
            event,
            zone: zone,
            twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
            going: going,
          );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The tile's day, heard first, as the tile is seen first.
        Semantics(label: eventCardDaySpoken(strings, day)),
        OneLineText(
          event.title,
          style: cancelled
              ? AppTextStyles.bodyStrong.copyWith(
                  color: c.textMuted,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: c.textMuted,
                )
              : AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        // Who cancelled it wraps, as MvpEvents draws it (no ellipsis);
        // the details keep to one line.
        if (details != null && cancelled)
          Text(
            details,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          )
        else if (details != null)
          OneLineText(
            details,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    return TextAndEnd(
      endLeads: true,
      endMaxShare: null,
      beside: AppSpacing.space3,
      underGap: AppSpacing.space3,
      end: DateTile(
        day: day,
        today: today,
        state: cancelled
            ? DateTileState.past
            : DateTileState.forEvent(
                upNext: upNext,
                answered: summary.myAnswer != null,
              ),
      ),
      text: EventCoverRow(
        eventId: event.id,
        child: TextAndEnd(
          text: words,
          end: cancelled
              ? AppChip(label: strings.eventChipCancelled, compact: true)
              : chip ?? AnswerChip(answer: summary.myAnswer),
        ),
      ),
    );
  }
}
