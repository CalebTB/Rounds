import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../chat_cards/live_card.dart';
import '../crew/crew_group.dart';

/// The event a headcount became, in the crew chat (V2HeadcountDone; Chat
/// piece 2, Builds 14). From Chat piece 5 (Builds 5) it is the chat's one
/// event card (`LiveCard`, V2ChatCardRsvp): "Priya made an event", its
/// name, day, time and place, Going, Maybe and Can't go to answer right
/// on it, the faces of those going and Open. A cancelled event dims
/// (V2ChatCardGone).
///
/// Open goes to the event inside the Crew tab
/// (`AppRoutes.eventFromCrewChat`), where the event page and everything it
/// opens live, with the tab bar: the crew chat covers the tab bar, so the
/// page can't open over it as Motion 14 opens it in a tab (Caleb's
/// simulator test, Dec 14). Its back names the crew chat and goes back to
/// it (Caleb, Dec 15). An event the reader can't read shows nothing.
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
    eventId: eventId,
    kind: LiveCardKind.event,
    makerId: null,
    makerName: null,
    time: null,
    crew: crew,
    viewerId: viewerId,
    fallback: const SizedBox.shrink(),
    openIn: AppRoutes.crew,
    crewChatGroupId: crew.id,
    hostMade: true,
  );
}
