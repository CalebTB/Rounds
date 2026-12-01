import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/event_summary.dart';
import '../events/event_words.dart';
import 'home_rsvp_card.dart';
import 'up_next_footer.dart';

/// Home's one hero (MvpHome; Card README, Up next card): the soonest
/// event, which opens its page ([onOpen]). While it waits on your answer
/// the three choices sit in it, and answering turns them into your chip,
/// which opens them again (`HomeRsvpCard`, Motion 5). A screen reader
/// hears the card's words as one button: the day, Up next, the title, the
/// time and place, who is going and your answer; the choices and the chip
/// are their own.
class UpNextCard extends StatelessWidget {
  const UpNextCard({
    super.key,
    required this.summary,
    required this.going,
    required this.goingCount,
    required this.today,
    required this.zone,
    required this.onOpen,
  });

  final EventSummary summary;

  /// The group's members going (`goingMembers`).
  final List<CrewMember> going;

  /// Everyone going, guests included (`goingHeadcount`).
  final int goingCount;
  final CalendarDay today;
  final PhoneTimeZone zone;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return HomeRsvpCard(
      kind: AppCardKind.hero,
      eventId: summary.event.id,
      listed: summary.myAnswer,
      onOpen: onOpen,
      body: (context, answer, chip) => UpNextCardBody(
        summary: summary,
        going: going,
        goingCount: goingCount,
        today: today,
        zone: zone,
        chip: chip,
      ),
    );
  }
}

/// What the Up next card holds (MvpHome): the large coral date tile, then
/// UP NEXT in `overline`, the title in `title-2` and "5 PM · Jordan's
/// place" in `callout` and `text-muted`, `space-3` from the tile; `space-4`
/// under them, the faces of who is going with "8 going", and your answer's
/// chip at the end. While nobody is going there is no footer: the chip sits
/// beside the title and time, as on the Events tab's cards, and goes under
/// them when it would crowd them (Sprint 2, decision 34).
///
/// The title and the details wrap rather than end in "…", as the board
/// draws them; a one-word title wider than the card shrinks to fit
/// (`OneWordFits`). When a word of them wouldn't fit beside the tile, the tile
/// goes over them (`TextAndEnd`); the footer gives way as `UpNextFooter`
/// says.
class UpNextCardBody extends StatelessWidget {
  const UpNextCardBody({
    super.key,
    required this.summary,
    required this.going,
    required this.goingCount,
    required this.today,
    required this.zone,
    required this.chip,
  });

  final EventSummary summary;
  final List<CrewMember> going;
  final int goingCount;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// Your answer's chip, or Reply.
  final Widget chip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final event = summary.event;
    final day = event.datedStart.dayIn(zone);
    final details = eventCardDetails(
      strings,
      event,
      zone: zone,
      twentyFourHour: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The tile's day, heard first, as the tile is seen first.
        Semantics(label: eventCardDaySpoken(strings, day)),
        Text(
          strings.homeUpNext.toUpperCase(),
          style: AppTextStyles.overline.copyWith(color: c.textMuted),
        ),
        // A one-word title wider than the card shrinks to fit.
        OneWordFits(
          event.title,
          style: AppTextStyles.title2.copyWith(color: c.text),
        ),
        if (details != null)
          Text(
            details,
            style: AppTextStyles.callout.copyWith(color: c.textMuted),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        TextAndEnd(
          endLeads: true,
          endMaxShare: null,
          beside: AppSpacing.space3,
          underGap: AppSpacing.space3,
          end: DateTile(
            day: day,
            today: today,
            state: DateTileState.upNext,
            size: DateTileSize.large,
          ),
          // Nobody going yet: the chip beside the words (decision 34).
          text: going.isEmpty ? TextAndEnd(text: words, end: chip) : words,
        ),
        if (going.isNotEmpty)
          UpNextFooter(going: going, count: goingCount, chip: chip),
      ],
    );
  }
}
