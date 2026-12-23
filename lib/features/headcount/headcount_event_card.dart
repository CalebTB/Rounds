import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../chat/chat_room.dart';
import '../chat_cards/live_card.dart';
import '../crew/crew_group.dart';

/// The event a headcount became, in the crew chat (V2HeadcountDone; Chat
/// piece 2, Builds 14). From Chat piece 5 (Builds 5) it is the chat's one
/// event card (`LiveCard`, V2ChatCardRsvp): "Priya made an event", its
/// name, day, time and place, Going, Maybe and Can't go to answer right
/// on it, the faces of those going and Open. A cancelled event dims
/// (V2ChatCardGone).
///
/// Open opens the event as an event card on Home does, the card growing
/// into its page (Motion 14), over the crew chat with no tab bar; what the
/// page opens opens over the crew chat too, and Back, or a swipe in from
/// the edge, shrinks the page into its card, in the crew chat as it was
/// left (`EventCardOpener.overCrewChat`, Caleb, Dec 15). An event the
/// reader can't read shows nothing.
class HeadcountEventCard extends StatelessWidget {
  const HeadcountEventCard({
    super.key,
    required this.eventId,
    required this.crew,
    required this.viewerId,
    required this.zone,
    required this.today,
  });

  final String eventId;
  final CrewGroup crew;
  final String? viewerId;
  final PhoneTimeZone zone;
  final CalendarDay today;

  @override
  Widget build(BuildContext context) => LiveCard(
    room: ChatRoom.group(crew.id),
    eventId: eventId,
    kind: LiveCardKind.event,
    makerId: null,
    makerName: null,
    time: null,
    crew: crew,
    viewerId: viewerId,
    fallback: const SizedBox.shrink(),
    hostMade: true,
  );
}
