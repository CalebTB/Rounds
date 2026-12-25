import '../../core/navigation/app_routes.dart';
import '../../core/setup/setup_gate.dart';
import '../crew/crew_providers.dart';
import '../home/home_answer_controller.dart';
import '../home/home_reply_target.dart';
import 'tour_anchor.dart';
import 'tour_stop.dart';

/// Every stop of the tour, in the order the eye travels: the top bar,
/// Home's content, then the tabs left to right (tour-1, Builds 9 and
/// "The pick").
///
/// Picked on Dec 17, 2026 by the deep dive's rules; `docs/tour-pick.md`
/// is the record of every candidate, in or out, and why. A starter alone
/// in a new group sees six (no crew chat, Circles or plan to answer); a
/// joiner with a plan to answer sees all nine.
///
/// Adding a stop is an entry here, its two strings and one `TourAnchor`
/// round its control; removing one deletes the three.
final List<TourStop> tourStops = [
  TourStop(
    id: 'groupSelector',
    feature: 'Groups',
    tab: AppRoutes.home,
    anchor: TourAnchorId.groupSelector,
    title: (s) => s.tourStopGroupsTitle,
    line: (s) => s.tourStopGroupsLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
  TourStop(
    id: 'bell',
    feature: 'Notifications',
    tab: AppRoutes.home,
    anchor: TourAnchorId.bell,
    title: (s) => s.tourStopBellTitle,
    line: (s) => s.tourStopBellLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
  TourStop(
    id: 'newEvent',
    feature: 'Events',
    tab: AppRoutes.home,
    anchor: TourAnchorId.newEvent,
    title: (s) => s.tourStopNewEventTitle,
    line: (s) => s.tourStopNewEventLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
  TourStop(
    id: 'reply',
    feature: 'RSVP',
    tab: AppRoutes.home,
    anchor: TourAnchorId.homeReply,
    title: (s) => s.tourStopReplyTitle,
    line: (s) => s.tourStopReplyLine,
    showsWhen: _aPlanWaitsOnYou,
    since: '1.6.0',
  ),
  TourStop(
    id: 'events',
    feature: 'Events',
    tab: AppRoutes.events,
    anchor: TourAnchorId.tabEvents,
    title: (s) => s.tourStopEventsTitle,
    line: (s) => s.tourStopEventsLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
  TourStop(
    id: 'crew',
    feature: 'Crew',
    tab: AppRoutes.crew,
    anchor: TourAnchorId.tabCrew,
    title: (s) => s.tourStopCrewTitle,
    line: (s) => s.tourStopCrewLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
  TourStop(
    id: 'crewChat',
    feature: 'Chat',
    tab: AppRoutes.crew,
    anchor: TourAnchorId.crewChat,
    title: (s) => s.tourStopCrewChatTitle,
    line: (s) => s.tourStopCrewChatLine,
    showsWhen: _someoneBesidesYou,
    since: '1.6.0',
  ),
  TourStop(
    id: 'circles',
    feature: 'Circles',
    tab: AppRoutes.crew,
    anchor: TourAnchorId.crewCircles,
    title: (s) => s.tourStopCirclesTitle,
    line: (s) => s.tourStopCirclesLine,
    showsWhen: _someoneBesidesYou,
    since: '1.6.0',
  ),
  TourStop(
    id: 'money',
    feature: 'Money',
    tab: AppRoutes.money,
    anchor: TourAnchorId.tabMoney,
    title: (s) => s.tourStopMoneyTitle,
    line: (s) => s.tourStopMoneyLine,
    showsWhen: _always,
    since: '1.6.0',
  ),
];

/// The top bar and the tab bar are there for everyone in a group.
bool _always(TourRead read) => true;

/// A plan on Home still shows its choices: Up next or one under Coming
/// up waits on your answer, and you haven't just picked one in its card
/// (`homeReplyTargetProvider`, as `HomeRsvpCard` reads it).
bool _aPlanWaitsOnYou(TourRead read) {
  final eventId = read(homeReplyTargetProvider);
  return eventId != null && read(homeAnswerProvider(eventId)) == null;
}

/// The group has someone besides you: the Crew tab shows the crew chat's
/// card and Circles only then (`CrewList`, MvpCrewSolo).
bool _someoneBesidesYou(TourRead read) {
  final groupId = read(currentGroupIdProvider);
  if (groupId == null) return false;
  final members = read(crewGroupProvider(groupId)).value?.members;
  return members != null && members.length > 1;
}
