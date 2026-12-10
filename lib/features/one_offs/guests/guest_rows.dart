import '../../../core/clock/calendar_day.dart';
import '../../../core/clock/phone_time_zone.dart';
import '../../crew/crew_group.dart';
import '../../event/guest_list.dart';
import '../../events/rsvp_response.dart';
import '../event_person.dart';

/// [person], the [place]th on an event (`event_people`), as a row of its
/// guest list (Sprint 17), as [personId] sees it: their guest row's id, so
/// the host can remove them, with [markLink] "Answered by link" when they
/// did (a group event's guests, V2GuestList), and with no reply, how many days ago on [today] in [zone] they first came through
/// the link, when the server says.
GuestRow guestRowOf(
  EventPerson person, {
  required int place,
  required String? personId,
  CalendarDay? today,
  PhoneTimeZone? zone,
  bool markLink = false,
}) {
  final invited = person.invitedAt;
  final int? days =
      person.answer != null || invited == null || today == null || zone == null
      ? null
      : zone.dayOf(invited).daysUntil(today);
  return GuestRow(
    member: CrewMember.onEvent(
      id: person.key,
      firstName: person.displayName,
      joinOrder: place,
      role: person.isHost ? CrewRole.owner : CrewRole.member,
    ),
    isYou: personId != null && person.userId == personId,
    isHost: person.isHost,
    guests: person.answer == RsvpResponse.going ? person.plusOnes : 0,
    invitedDaysAgo: days == null ? null : (days < 0 ? 0 : days),
    guestId: person.isHost ? null : person.guestId,
    byLink: markLink && person.answeredByLink,
  );
}
