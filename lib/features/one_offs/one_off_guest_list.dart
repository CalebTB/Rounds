import '../crew/crew_group.dart';
import '../event/guest_list.dart';
import '../events/event.dart';
import '../events/rsvp_response.dart';
import 'event_person.dart';

/// A one-off's guest list (V2OneOffGuests, Sprint 17), from everyone on it
/// (`event_people`) as [personId] sees it: the host, members who answered
/// and every guest, web guests included, in the guest list's four parts,
/// No reply yet, Going, Maybe and Can't go, the host first, then you.
/// Going counts each person's plus-ones.
///
/// When anyone was invited isn't known here, so no row says it.
GuestList oneOffGuestList({
  required Event event,
  required List<EventPerson> people,
  required String personId,
}) {
  final rows = [
    for (final (place, person) in people.indexed)
      (
        answer: person.answer,
        row: GuestRow(
          member: CrewMember.onEvent(
            id: person.key,
            firstName: person.displayName,
            joinOrder: place,
            role: person.isHost ? CrewRole.owner : CrewRole.member,
          ),
          isYou: person.userId == personId,
          isHost: person.isHost,
          guests: person.answer == RsvpResponse.going ? person.plusOnes : 0,
        ),
      ),
  ];
  List<GuestRow> part(RsvpResponse? answer) {
    final inPart = [
      for (final each in rows)
        if (each.answer == answer) each.row,
    ];
    return [
      ...inPart.where((row) => row.isHost),
      ...inPart.where((row) => row.isYou && !row.isHost),
      ...inPart.where((row) => !row.isYou && !row.isHost),
    ];
  }

  return GuestList(
    event: event,
    noReply: part(null),
    going: part(RsvpResponse.going),
    maybe: part(RsvpResponse.maybe),
    cantGo: part(RsvpResponse.no),
  );
}
