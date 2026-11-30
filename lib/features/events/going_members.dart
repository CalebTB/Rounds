import '../crew/crew_group.dart';
import 'event_summary.dart';

/// Who of [crew]'s active members is going to [summary]'s event, in the
/// order they answered, for the faces and the headcount on a card.
///
/// Someone who left the group keeps their answer on the server, but isn't
/// counted or shown, as on the event page (`EventView`), so a card's "8
/// going" is the page's.
List<CrewMember> goingMembers(EventSummary summary, CrewGroup crew) => [
  for (final id in summary.goingIds) ?crew.member(id),
];

/// How many are going to [summary]'s event, as a card counts them: [crew]'s
/// active members going, and the guests they bring (Sprint 5, "Going with
/// 2 guests counts as 3").
int goingHeadcount(EventSummary summary, CrewGroup crew) => [
  for (final member in goingMembers(summary, crew))
    1 + (summary.guests[member.id] ?? 0),
].fold(0, (sum, each) => sum + each);
