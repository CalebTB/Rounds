import '../../event/event_view.dart';
import '../../events/rsvp_response.dart';
import '../event_person.dart';

/// [view] of a group event with guests, with the guests on it from
/// [people] (`event_people`) counted (Sprint 17, V2EventGuests): those
/// going with their plus-ones, and those who said Maybe. A guest's answer
/// isn't among the group's, so nobody counts twice.
EventView withLinkGuestCounts(EventView view, List<EventPerson> people) {
  var going = 0;
  var maybe = 0;
  for (final person in people) {
    if (person.kind != EventPersonKind.guest || person.isHost) continue;
    switch (person.answer) {
      case RsvpResponse.going:
        going += 1 + person.plusOnes;
      case RsvpResponse.maybe:
        maybe += 1;
      case RsvpResponse.no:
      case null:
        break;
    }
  }
  return going == 0 && maybe == 0
      ? view
      : view.withLinkGuests(going: going, maybe: maybe);
}
