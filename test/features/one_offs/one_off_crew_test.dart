// A one-off's people as a crew (Sprint 17): everyone on it for the event
// page, and the accounts alone for money and Secret Santa.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off_crew.dart';

void main() {
  const people = [
    EventPerson(
      kind: EventPersonKind.member,
      userId: 'sam',
      displayName: 'Sam',
      isHost: true,
      answer: RsvpResponse.going,
    ),
    EventPerson(
      kind: EventPersonKind.guest,
      userId: 'priya',
      guestId: 'guest-priya',
      displayName: 'Priya',
      isHost: false,
    ),
    EventPerson(
      kind: EventPersonKind.guest,
      guestId: 'guest-kai',
      displayName: 'Kai',
      isHost: false,
      answeredByLink: true,
    ),
  ];

  List<String> names({bool accountsOnly = false}) => [
    for (final member in oneOffCrew(
      eventId: 'event-1',
      title: 'Game night',
      people: people,
      accountsOnly: accountsOnly,
    ).members)
      member.firstName,
  ];

  test('everyone on it, the web guest too', () {
    expect(names(), ['Sam', 'Priya', 'Kai']);
  });

  test('Secret Santa and money get the accounts alone', () {
    expect(names(accountsOnly: true), ['Sam', 'Priya']);
  });

  test('the host owns it', () {
    expect(
      oneOffCrew(
        eventId: 'event-1',
        title: 'Game night',
        people: people,
      ).ownerId,
      'sam',
    );
  });
}
