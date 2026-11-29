import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answer_chip.dart';
import 'event_summary.dart';
import 'event_words.dart';

/// One upcoming event on the Events tab (MvpEvents; Card README, Event
/// card): a standard card that opens the event, holding [EventCardBody].
/// A screen reader hears it as one button: the day, the title, the
/// details and your answer.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.going,
    required this.upNext,
    required this.onOpen,
  });

  final EventSummary summary;

  /// Today on this phone's calendar, for the tile's label.
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// How many of the group's members are going (`goingMembers`).
  final int going;

  /// Whether it is the soonest event, the one coral tile on the screen.
  final bool upNext;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: AppCard(
        onTap: onOpen,
        child: EventCardBody(
          summary: summary,
          today: today,
          zone: zone,
          going: going,
          upNext: upNext,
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
class EventCardBody extends StatelessWidget {
  const EventCardBody({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.going,
    required this.upNext,
  });

  final EventSummary summary;
  final CalendarDay today;
  final PhoneTimeZone zone;
  final int going;
  final bool upNext;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = summary.event;
    final day = event.start.dayIn(zone);
    final details = eventCardDetails(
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
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        if (details != null)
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
        state: DateTileState.forEvent(
          upNext: upNext,
          answered: summary.myAnswer != null,
        ),
      ),
      text: TextAndEnd(
        text: words,
        end: AnswerChip(answer: summary.myAnswer),
      ),
    );
  }
}
