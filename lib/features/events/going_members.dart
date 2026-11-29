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
