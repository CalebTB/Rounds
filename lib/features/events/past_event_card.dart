import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/event_cover_amounts.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../photos/cover/event_cover_card.dart';
import 'event_summary.dart';
import 'event_words.dart';

/// One past event on the Events tab's Past view (MvpEventsPast): a
/// standard card that opens the event's page, holding the date tile in the
/// Past tone, the title in `body-strong`, and "8 went" in `footnote` and
/// `text-muted` under it, `space-3` from the tile. Nobody went: no line.
///
/// One with a cover has it across its top (V2EventsPastCover,
/// `EventCoverCard`), and one with photos says how many: "8 went · 18
/// photos".
///
/// The board's "all settled" and "You owe $18" are Money's (Sprint 10) and
/// aren't shown yet.
///
/// A cancelled past event stays, as a cancelled one does under Upcoming
/// (MvpEvents' Trivia night): its title struck through in `text-muted`,
/// [cancelledLine] in place of who went, and the Cancelled chip.
///
/// The title and who went keep to one line and end in "…" (`OneLineText`);
/// the tile goes over them and the chip under them once a word wouldn't
/// fit beside them (`TextAndEnd`). A screen reader hears one button: the
/// day, the title and the line.
class PastEventCard extends StatelessWidget {
  const PastEventCard({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.went,
    required this.onOpen,
    this.photos = 0,
    this.cancelledLine,
  });

  final EventSummary summary;

  /// Today on this phone's calendar, for the tile's label.
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// Everyone who said Going, with their guests (`goingHeadcount`).
  final int went;

  /// How many photos it has (`eventPhotoCountsProvider`).
  final int photos;
  final VoidCallback onOpen;

  /// For a cancelled event, who cancelled it (`eventCancelledLine`).
  final String? cancelledLine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = summary.event;
    final day = event.datedStart.dayIn(zone);
    final cancelled = event.isCancelled;
    final line = cancelled
        ? cancelledLine
        : eventDetailsLine(strings, [
            if (went > 0) strings.eventsPastWent(went),
            if (photos > 0) strings.eventCoverPhotoCount(photos),
          ]);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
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
        // Who cancelled it wraps, as under Upcoming; who went keeps to one
        // line.
        if (line != null && cancelled)
          Text(line, style: AppTextStyles.footnote.copyWith(color: c.textMuted))
        else if (line != null)
          OneLineText(
            line,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    return MergeSemantics(
      child: EventCoverCard(
        eventId: event.id,
        height: EventCoverAmounts.pastCard,
        onTap: onOpen,
        child: TextAndEnd(
          endLeads: true,
          endMaxShare: null,
          beside: AppSpacing.space3,
          underGap: AppSpacing.space3,
          end: DateTile(day: day, today: today, state: DateTileState.past),
          text: cancelled
              ? TextAndEnd(
                  text: words,
                  end: AppChip(
                    label: strings.eventChipCancelled,
                    compact: true,
                  ),
                )
              : words,
        ),
      ),
    );
  }
}
