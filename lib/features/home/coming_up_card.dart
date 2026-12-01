import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/widgets/widgets.dart';
import '../events/event_card.dart';
import '../events/event_summary.dart';
import '../events/poll_card_body.dart';
import '../events/poll_swap.dart';
import 'home_rsvp_card.dart';

/// One event under Coming up on Home (MvpHome): the Events tab's card
/// (`EventCardBody`), "7 PM · Sam's · 5 going" and its chip, and, while
/// it waits on your answer, the three choices in it (`HomeRsvpCard`,
/// Motion 5). Its tile is `coral-tint` while it waits and `bg` once
/// answered; Up next has the screen's one coral tile.
///
/// A cancelled one is struck through with its Cancelled chip and
/// [cancelledLine], and can't be answered.
///
/// A date poll with no day yet is the Events tab's poll card
/// (`PollCardBody`), with Vote until you have voted and no choices: it is
/// answered on its page. Once its host picks the day it crossfades to the
/// event's card (`PollSwap`).
class ComingUpCard extends StatelessWidget {
  const ComingUpCard({
    super.key,
    required this.summary,
    required this.today,
    required this.zone,
    required this.going,
    required this.onOpen,
    this.cancelledLine,
  });

  final EventSummary summary;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// How many are going, guests included (`goingHeadcount`).
  final int going;
  final VoidCallback onOpen;
  final String? cancelledLine;

  @override
  Widget build(BuildContext context) {
    final polling = summary.event.hasNoDay;
    return PollSwap(
      polling: polling,
      child: polling
          ? MergeSemantics(
              child: AppCard(
                onTap: onOpen,
                child: PollCardBody(summary: summary, zone: zone),
              ),
            )
          : _answerable(),
    );
  }

  Widget _answerable() {
    return HomeRsvpCard(
      eventId: summary.event.id,
      listed: summary.myAnswer,
      answerable: !summary.event.isCancelled,
      onOpen: onOpen,
      body: (context, answer, chip) => EventCardBody(
        summary: summary.withAnswer(answer),
        today: today,
        zone: zone,
        going: going,
        upNext: false,
        cancelledLine: cancelledLine,
        chip: chip,
      ),
    );
  }
}
