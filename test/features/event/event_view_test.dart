// What the event page counts: only the group's active members, with your
// own answer as the page shows it; no reply is the members who haven't
// answered; a host who left isn't named.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/event/event_view.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_detail.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

CrewMember member(String id, int order) => CrewMember(
  id: id,
  firstName: id,
  birthMonth: 1,
  birthDay: 1,
  role: order == 0 ? CrewRole.owner : CrewRole.member,
  joinedAt: DateTime.utc(2026, 11, 1),
  joinOrder: order,
);

final crew = CrewGroup(
  id: 'g',
  name: 'The Usuals',
  ownerId: 'sam',
  members: [
    for (final (i, id) in ['sam', 'jordan', 'alex', 'riley'].indexed)
      member(id, i),
  ],
);

EventDetail detail(
  Map<String, RsvpResponse> answers, {
  String host = 'jordan',
}) => EventDetail(
  event: Event(
    id: 'e',
    groupId: 'g',
    creatorId: host,
    title: 'Friendsgiving',
    start: const StartsOn(CalendarDay(2026, 11, 28)),
    // Not read here: only past events read it.
    endsAt: DateTime.utc(2027),
    secretSanta: false,
    createdAt: DateTime.utc(2026, 11, 1),
  ),
  answers: answers,
);

void main() {
  test('counts the members only, your shown answer in place of yours', () {
    final view = EventView.of(
      detail: detail({
        'jordan': RsvpResponse.going,
        'gone': RsvpResponse.going,
        'alex': RsvpResponse.no,
        'sam': RsvpResponse.maybe,
      }),
      crew: crew,
      personId: 'alex',
      myAnswer: RsvpResponse.going,
    );
    expect(view.youreGoing, isTrue);
    expect([for (final m in view.othersGoing) m.id], ['jordan']);
    expect(view.goingCount, 2);
    expect(view.maybeCount, 1);
    expect(view.noReplyCount, 1);
    expect(view.host?.firstName, 'jordan');
    expect(view.hosting, isFalse);
  });

  test('no answer of yours counts you as no reply', () {
    final view = EventView.of(
      detail: detail({'alex': RsvpResponse.going}),
      crew: crew,
      personId: 'alex',
      myAnswer: null,
    );
    expect(view.goingCount, 0);
    expect(view.noReplyCount, 4);
  });

  test('a host who left has no name; your own event is yours', () {
    expect(
      EventView.of(
        detail: detail({}, host: 'gone'),
        crew: crew,
        personId: 'alex',
        myAnswer: null,
      ).host,
      isNull,
    );
    final mine = EventView.of(
      detail: detail({}, host: 'alex'),
      crew: crew,
      personId: 'alex',
      myAnswer: null,
    );
    expect(mine.hosting, isTrue);
  });
}
