// The boards' one-offs, for the shots of Sprint 17: Maya's housewarming on
// Sat, Dec 5, where Sam is a guest; Sam's 30th on Dec 19, which Sam hosts;
// and Sam's Game night at mine on Nov 14, which is over. The names the
// boards have past Sam and Jordan (Maya, Priya, Marcus, Dana) are the other
// test people's here.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/links/incoming_links.dart';
import 'package:rounds/features/bring/state/bring_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_off.dart';

import '../features/bring/bring_screen_kit.dart' show HeldBringRepository;
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_chat_repository.dart';
import '../support/fake_clock.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_event_photos.dart';
import '../support/fake_events_repository.dart';
import '../support/fake_last_group_store.dart';
import '../support/fake_money_repository.dart';
import '../support/fake_one_offs_repository.dart';
import '../support/fake_time_zone.dart';

final sam = testPeople[0];
final maya = testPeople[1];
final priya = testPeople[2];
final marcus = testPeople[3];
final dana = testPeople[4];
final jordan = testPeople[5];

const _zone = FakeTimeZone.central;
const _going = RsvpResponse.going;
const _maybe = RsvpResponse.maybe;

/// The boards' names for the test people.
final _names = {
  sam.id: 'Sam',
  maya.id: 'Maya',
  priya.id: 'Priya',
  marcus.id: 'Marcus',
  dana.id: 'Dana',
  jordan.id: 'Jordan',
};

/// [person] on an event, with an account.
EventPerson _account(
  TestPerson person, {
  RsvpResponse? answer = _going,
  int plusOnes = 0,
  bool host = false,
}) => EventPerson(
  kind: host ? EventPersonKind.member : EventPersonKind.guest,
  userId: person.id,
  guestId: host ? null : 'guest-${person.id}',
  displayName: _names[person.id]!,
  isHost: host,
  answer: answer,
  plusOnes: plusOnes,
);

/// A guest who answered on the web, named [name].
EventPerson webGuest(
  String name, {
  RsvpResponse? answer = _going,
  int plusOnes = 0,
  DateTime? invitedAt,
}) => EventPerson(
  kind: EventPersonKind.guest,
  guestId: 'guest-$name',
  displayName: name,
  isHost: false,
  answer: answer,
  plusOnes: plusOnes,
  answeredByLink: true,
  invitedAt: invitedAt,
);

/// Sam's one-offs as the boards have them, at noon on Saturday, Nov 28,
/// 2026, in Central. [inside] is the one the app opens in, or null for
/// Home.
class OneOffBoard {
  OneOffBoard() {
    crew = FakeCrewRepository(
      caller: () => auth.current?.id,
      clock: clock,
      people: {
        ...fakePeople,
        for (final MapEntry(key: id, value: name) in _names.entries)
          id: (firstName: name, birthMonth: 5, birthDay: 20),
      },
    );
    groupId = crew.addGroup(
      name: 'The Usuals',
      members: [sam.id, jordan.id, priya.id, marcus.id, dana.id],
    );
    events = FakeEventsRepository.forCrew(
      crew,
      caller: () => auth.current?.id,
      clock: clock,
      zone: _zone,
    );
    housewarming = _housewarming();
    birthday = _birthday();
    gameNight = _gameNight();
    oneOffs.oneOffs[sam.id] = [
      _row(housewarming, 'Maya’s housewarming', const CalendarDay(2026, 12, 5)),
      _row(birthday, 'Sam’s 30th', const CalendarDay(2026, 12, 19), host: true),
      _row(
        gameNight,
        'Game night at mine',
        const CalendarDay(2026, 11, 14),
        host: true,
      ),
    ];
  }

  final auth = FakeAuth.signedInAs(sam);
  final clock = FakeClock(
    _zone.momentAt(const CalendarDay(2026, 11, 28), const ClockTime(12, 0)),
  );
  final lastGroup = FakeLastGroupStore();
  late final oneOffs = FakeOneOffsRepository(caller: () => auth.current?.id);
  late final money = FakeMoneyRepository(
    me: () => auth.current?.id,
    now: () => clock.now().toUtc(),
  );
  late final chat = FakeChatRepository(
    caller: () => auth.current?.id,
    now: () => clock.now().toUtc(),
  );
  late final FakeCrewRepository crew;
  late final FakeEventsRepository events;
  late final HeldBringRepository bring;
  late final String groupId;
  late final String housewarming;
  late final String birthday;
  late final String gameNight;

  /// Maya's, a week on at 7 PM: 8 going, Tess a maybe, Alex with no reply.
  String _housewarming() {
    final id = events.addEvent(
      groupId: null,
      creatorId: maya.id,
      title: 'Maya’s housewarming',
      start: _at(const CalendarDay(2026, 12, 5), 19),
      placeName: 'Maya’s new place',
      address: '31 Orchard Lane, Springfield',
      note: 'Come see the place. Shoes off.',
      bringListOn: true,
    );
    events.oneOffGuests[id] = {
      for (final person in [sam, priya, marcus, dana, jordan]) person.id,
    };
    oneOffs.people[id] = [
      _account(maya, host: true),
      _account(sam),
      _account(priya, plusOnes: 1),
      _account(jordan),
      _account(marcus, plusOnes: 1),
      _account(dana),
      webGuest('Tess', answer: _maybe),
      webGuest(
        'Alex',
        answer: null,
        invitedAt: clock.now().subtract(const Duration(days: 5)).toUtc(),
      ),
    ];
    _answers(id);
    bring =
        HeldBringRepository(
            caller: () => auth.current?.id,
            eventId: id,
            groupId: groupId,
            hostId: maya.id,
          )
          ..put('A bag of ice', by: maya, claimedBy: jordan)
          ..put('Folding chairs', by: maya)
          ..put('Something fizzy', by: maya);
    chat.addText(
      id,
      authorId: maya.id,
      body: 'parking is on the street',
      sentAt: clock.now().subtract(const Duration(hours: 1)),
    );
    return id;
  }

  /// Sam's, on Dec 19 at 8 PM: 9 going, 2 maybe, 3 can't.
  String _birthday() {
    final id = events.addEvent(
      groupId: null,
      creatorId: sam.id,
      title: 'Sam’s 30th',
      start: _at(const CalendarDay(2026, 12, 19), 20),
      placeName: 'The Alibi',
      address: '88 Canal Street, Springfield',
    );
    events.oneOffGuests[id] = {
      for (final person in [priya, marcus, dana, jordan]) person.id,
    };
    oneOffs.people[id] = [
      _account(sam, host: true),
      _account(priya),
      _account(marcus, plusOnes: 1),
      webGuest('Tess', answer: _maybe),
      webGuest('Robin', answer: _maybe),
      _account(dana, plusOnes: 1),
      _account(jordan),
      webGuest('Kai', plusOnes: 1),
      for (final name in ['Lee', 'Noor', 'Theo'])
        webGuest(name, answer: RsvpResponse.no),
    ];
    _answers(id);
    return id;
  }

  /// Sam's, two weeks ago: 6 came, and the $60 pizza is all paid back.
  String _gameNight() {
    const day = CalendarDay(2026, 11, 14);
    final id = events.addEvent(
      groupId: null,
      creatorId: sam.id,
      title: 'Game night at mine',
      start: _at(day, 19),
      placeName: 'Sam’s place',
    );
    final came = [sam, maya, jordan, priya];
    events.oneOffGuests[id] = {for (final person in came.skip(1)) person.id};
    oneOffs.people[id] = [
      _account(sam, host: true),
      for (final person in came.skip(1)) _account(person),
      webGuest('Robin'),
      webGuest('Kai'),
    ];
    _answers(id);
    final paid = _zone.momentAt(day, const ClockTime(23, 0)).toUtc();
    money.put(
      Expense(
        id: 'pizza',
        eventId: id,
        eventTitle: 'Game night at mine',
        payerId: sam.id,
        amountCents: 6000,
        note: 'Pizza and drinks',
        createdAt: paid,
        shares: [
          for (final person in came)
            ExpenseShare(
              personId: person.id,
              amountCents: 1500,
              paidAt: paid,
              markedBy: person.id,
            ),
        ],
      ),
    );
    return id;
  }

  /// Gives every account on [id] its answer on the event itself too.
  void _answers(String id) {
    for (final person in oneOffs.people[id]!) {
      if ((person.userId, person.answer) case (final user?, final answer?)) {
        events.putAnswer(id, user, answer, guests: person.plusOnes);
      }
    }
  }

  static EventStart _at(CalendarDay day, int hour) =>
      StartsAt(_zone.momentAt(day, ClockTime(hour, 0)));

  static OneOff _row(
    String id,
    String title,
    CalendarDay day, {
    bool host = false,
  }) => OneOff(
    eventId: id,
    title: title,
    startsAt: _zone.momentAt(day, const ClockTime(19, 0)).toUtc(),
    endsAt: _zone.momentAt(day, const ClockTime(23, 59)).toUtc(),
    timeZone: 'America/Chicago',
    muted: false,
    isHost: host,
    hostName: host ? null : 'Maya',
  );

  /// Friendsgiving in The Usuals with guests, Jordan's, today at 5 PM: four
  /// going from the group, Robin and Kai from the link, Dana no reply.
  String friendsgivingWithGuests() {
    final id = events.addEvent(
      groupId: groupId,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: _at(const CalendarDay(2026, 11, 28), 17),
      placeName: 'Jordan’s place',
      address: '214 Maple Street, Springfield',
      note: 'Doors at 5, food around 6.',
      guestsOn: true,
      createdAt: clock.now().subtract(const Duration(days: 5)).toUtc(),
    );
    for (final person in [jordan, sam, priya, marcus]) {
      events.putAnswer(id, person.id, _going);
    }
    oneOffs.people[id] = [
      _account(jordan, host: true),
      webGuest('Robin'),
      webGuest('Kai'),
    ];
    return id;
  }

  /// Pumps the app, inside [inside] when given, else on Home.
  Future<void> pump(
    WidgetTester tester, {
    String? inside,
    IncomingLinks? incomingLinks,
  }) {
    if (inside != null) lastGroup.oneOffs[sam.id] = inside;
    return pumpApp(
      tester,
      auth: auth,
      crew: crew,
      events: events,
      oneOffs: oneOffs,
      lastGroup: lastGroup,
      money: money,
      chat: chat,
      // As a group that never had Rounds+ (photos-1): the group's event a
      // guest opens has no Photos page.
      eventPhotos: FakeEventPhotos.free(),
      clock: clock,
      timeZone: _zone,
      incomingLinks: incomingLinks,
      overrides: [bringRepositoryProvider.overrideWithValue(bring)],
    );
  }
}
