import '../../../core/clock/calendar_day.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../event/guest_list.dart';
import '../../events/rsvp_response.dart';
import '../event_person.dart';
import '../one_off_guest_list.dart';
import 'guest_rows.dart';

/// A group event with guests' list (V2GuestList, Sprint 17): [members],
/// the group's own list, with the guests from its link kept apart. Those
/// going are their own part, "Guests · 2", under "Going from The Usuals";
/// those who said Maybe or Can't go join those parts; each says "Answered
/// by link" when they did. [groupName] heads Going and the footer.
///
/// The guests are the people of [people] (`event_people`) who are guests:
/// web guests and guests who claimed their row alike.
GuestList withLinkGuests(
  GuestList members, {
  required List<EventPerson> people,
  required String groupName,
  required String? personId,
  CalendarDay? today,
  PhoneTimeZone? zone,
}) {
  final guests = [
    for (final (place, person) in people.indexed)
      if (person.kind == EventPersonKind.guest && !person.isHost)
        (
          answer: person.answer,
          row: guestRowOf(
            person,
            place: place,
            personId: personId,
            today: today,
            zone: zone,
            markLink: true,
          ),
        ),
  ];
  List<GuestRow> part(RsvpResponse? answer) => [
    for (final each in guests)
      if (each.answer == answer) each.row,
  ];
  return GuestList(
    event: members.event,
    noReply: [...members.noReply, ...part(null)],
    going: members.going,
    maybe: [...members.maybe, ...part(RsvpResponse.maybe)],
    cantGo: [...members.cantGo, ...part(RsvpResponse.no)],
    linkGuests: hostThenYou(part(RsvpResponse.going)),
    withGuestsOf: groupName,
  );
}
