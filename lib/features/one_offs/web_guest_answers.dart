import '../events/event_detail.dart';
import 'event_person.dart';

/// [detail] with the answers of the guests who answered on the web only
/// (Sprint 17), from [people]: each by their guest row's id, with their
/// plus-ones, so Who's coming on a one-off's Event tab counts and shows
/// them beside the people with accounts (V2OneOffInside, "8 going · 1
/// maybe · 1 no reply"). Accounts' answers are [detail]'s own.
EventDetail withWebGuestAnswers(EventDetail detail, List<EventPerson> people) {
  final web = [
    for (final person in people)
      if (person.userId == null && person.answer != null) person,
  ];
  if (web.isEmpty) return detail;
  return EventDetail(
    event: detail.event,
    answers: {
      ...detail.answers,
      for (final person in web) person.key: person.answer!,
    },
    guests: {
      ...detail.guests,
      for (final person in web)
        if (person.plusOnes > 0) person.key: person.plusOnes,
    },
    poll: detail.poll,
  );
}
