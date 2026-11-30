// What the Events tab and Up next tests share: a group with events on a
// phone whose clock and zone the test sets, and ways to find the parts.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_time_zone.dart';
import '../home/home_support.dart';

/// The day the tests run on: Saturday, Nov 28, 2026, as on the boards'
/// Events tab, where Friendsgiving is that day.
const saturday = CalendarDay(2026, 11, 28);

/// A day in December 2026.
CalendarDay december(int day) => CalendarDay(2026, 12, day);

/// [hour]:[minute] on [day] in Central, where the events are made.
StartsAt central(CalendarDay day, int hour, [int minute = 0]) =>
    StartsAt(FakeTimeZone.central.momentAt(day, ClockTime(hour, minute)));

/// A group with events, its members signed in as [auth] says.
class EventsWorld {
  EventsWorld._(this.auth, this.crew, this.groupId, this.events, this.clock);

  /// [me] signed in, in "The Usuals" with [members] (the first its owner),
  /// on a clock at noon on [saturday] in Central.
  factory EventsWorld.of(TestPerson me, List<TestPerson> members) {
    final auth = FakeAuth.signedInAs(me);
    final world = groupOf(auth, members);
    final clock = FakeClock(
      FakeTimeZone.central.momentAt(saturday, const ClockTime(12, 0)),
    );
    final events = FakeEventsRepository.forCrew(
      world.crew,
      caller: () => auth.current?.id,
      clock: clock,
      // The events were made in Central, so their days end there: never
      // in the machine's own zone, which is UTC on CI.
      zone: FakeTimeZone.central,
    );
    return EventsWorld._(auth, world.crew, world.groupId, events, clock);
  }

  final FakeAuth auth;
  final HomeCrew crew;
  final String groupId;
  final FakeEventsRepository events;
  final FakeClock clock;

  /// Adds an event, made by [host] (Sam unless said), with each of
  /// [answers]. Returns its id.
  String add(
    String title,
    EventStart start, {
    String? place,
    TestPerson? host,
    Map<TestPerson, RsvpResponse> answers = const {},
  }) {
    final id = events.addEvent(
      groupId: groupId,
      creatorId: (host ?? sam).id,
      title: title,
      start: start,
      placeName: place,
    );
    for (final MapEntry(key: person, value: answer) in answers.entries) {
      events.putAnswer(id, person.id, answer);
    }
    return id;
  }

  /// Pumps the app on [phone] in [zone] at [textScale], on Home.
  Future<void> pump(
    WidgetTester tester, {
    PhoneTimeZone zone = FakeTimeZone.central,
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) => pumpApp(
    tester,
    auth: auth,
    crew: crew,
    events: events,
    clock: clock,
    timeZone: zone,
    phone: phone,
    textScale: textScale,
    settle: settle,
  );

  /// Pumps the app as [pump] does and opens the Events tab.
  Future<void> openEvents(
    WidgetTester tester, {
    PhoneTimeZone zone = FakeTimeZone.central,
    Phone phone = everydayPhone,
    double textScale = 1,
    bool settle = true,
  }) async {
    await pump(
      tester,
      zone: zone,
      phone: phone,
      textScale: textScale,
      settle: settle,
    );
    // While a load is held, the tabs come once the setup gate has looked.
    for (
      var i = 0;
      i < 20 && tabBarLabel(strings.tabEvents).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(tabBarLabel(strings.tabEvents));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump();
    }
  }
}

/// [text] on the Events tab.
Finder onEvents(String text) =>
    find.descendant(of: find.byType(EventsScreen), matching: find.text(text));

/// The Events tab's card with [title].
Finder cardOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(EventCard));

/// The cards' titles, top to bottom.
List<String> cardTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<EventCard>(find.byType(EventCard)))
    card.summary.event.title,
];
