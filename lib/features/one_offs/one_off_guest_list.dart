import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../event/guest_list.dart';
import '../events/event.dart';
import '../events/rsvp_response.dart';
import 'event_person.dart';
import 'guests/guest_rows.dart';

/// A one-off's guest list (V2OneOffGuests, Sprint 17), from everyone on it
/// (`event_people`) as [personId] sees it: the host, members who answered
/// and every guest, web guests included, in the guest list's four parts,
/// No reply yet, Going, Maybe and Can't go, the host first, then you.
/// Going counts each person's plus-ones.
///
/// Someone with no reply says how long ago they came through the link
/// ("Invited 5 days ago") on [today] in [zone], when the server says.
GuestList oneOffGuestList({
  required Event event,
  required List<EventPerson> people,
  required String personId,
  CalendarDay? today,
  PhoneTimeZone? zone,
}) {
  final rows = [
    for (final (place, person) in people.indexed)
      (
        answer: person.answer,
        row: guestRowOf(
          person,
          place: place,
          personId: personId,
          today: today,
          zone: zone,
        ),
      ),
  ];
  List<GuestRow> part(RsvpResponse? answer) => hostThenYou([
    for (final each in rows)
      if (each.answer == answer) each.row,
  ]);

  return GuestList(
    event: event,
    noReply: part(null),
    going: part(RsvpResponse.going),
    maybe: part(RsvpResponse.maybe),
    cantGo: part(RsvpResponse.no),
  );
}

/// [rows] with the host first, then you, then the rest in their order.
List<GuestRow> hostThenYou(List<GuestRow> rows) => [
  ...rows.where((row) => row.isHost),
  ...rows.where((row) => row.isYou && !row.isHost),
  ...rows.where((row) => !row.isYou && !row.isHost),
];
