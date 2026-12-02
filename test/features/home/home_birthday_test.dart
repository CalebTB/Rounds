// Home's birthday row (MvpHome; Sprint 8: "Home gains the birthday row: a
// reminder with a countdown and no button"): the group's next birthday,
// yours included, among Coming up's events by its day.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/coming_up_card.dart';
import 'package:rounds/features/home/home_birthday_row.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_time_zone.dart';
import '../events/events_support.dart';
import 'home_support.dart';

/// [me] in "The Usuals" with Sam, Jordan, Alex and Riley, each born on
/// the day [born] gives them (the test people's own otherwise: Sam Jan
/// 10, Jordan Feb 11, Alex Mar 12, Riley Apr 13), with MvpHome's events:
/// Friendsgiving today as Up next, Pizza + Mario Kart on Thu, Dec 3 and
/// the Holiday party on Sat, Dec 12 under Coming up, and a swap on Dec 19
/// that Coming up leaves to See all. Only [events] when given.
({FakeAuth auth, HomeCrew crew, FakeEventsRepository events, FakeClock clock})
birthdayWorld({
  TestPerson? me,
  Map<TestPerson, CalendarDay> born = const {},
  List<(String, CalendarDay)>? events,
}) {
  final auth = FakeAuth.signedInAs(me ?? sam);
  final world = groupOf(
    auth,
    [sam, jordan, alex, riley],
    people: {
      ...fakePeople,
      for (final MapEntry(key: person, value: day) in born.entries)
        person.id: (
          firstName: person.firstName,
          birthMonth: day.month,
          birthDay: day.day,
        ),
    },
  );
  final clock = FakeClock(
    FakeTimeZone.central.momentAt(saturday, const ClockTime(12, 0)),
  );
  final repo = FakeEventsRepository.forCrew(
    world.crew,
    caller: () => auth.current?.id,
    clock: clock,
    zone: FakeTimeZone.central,
  );
  for (final (title, day)
      in events ??
          [
            ('Friendsgiving', saturday),
            ('Pizza + Mario Kart', december(3)),
            ('Holiday party', december(12)),
            ('Secret Santa swap', december(19)),
          ]) {
    final id = repo.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: title,
      start: central(day, 19),
    );
    repo.putAnswer(id, (me ?? sam).id, RsvpResponse.going);
  }
  return (auth: auth, crew: world.crew, events: repo, clock: clock);
}

Future<void> pumpHome(
  WidgetTester tester,
  ({FakeAuth auth, HomeCrew crew, FakeEventsRepository events, FakeClock clock})
  world,
) => pumpApp(
  tester,
  auth: world.auth,
  crew: world.crew,
  events: world.events,
  clock: world.clock,
  timeZone: FakeTimeZone.central,
);

/// Coming up, top to bottom: each event's title, and "birthday" for the
/// birthday row.
List<String> comingUpOrder(WidgetTester tester) {
  final rows = <(double, String)>[
    for (final element in find.byType(ComingUpCard).evaluate())
      (
        tester.getTopLeft(find.byElementPredicate((e) => e == element)).dy,
        (element.widget as ComingUpCard).summary.event.title,
      ),
    for (final element in find.byType(HomeBirthdayRow).evaluate())
      (
        tester.getTopLeft(find.byElementPredicate((e) => e == element)).dy,
        'birthday',
      ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final row in rows) row.$2];
}

Finder get birthdayRow => find.byType(HomeBirthdayRow);

/// The words the birthday row shows beside its date tile.
List<String> birthdayWords(WidgetTester tester) {
  final tile = tester
      .widgetList<RichText>(
        find.descendant(
          of: find.descendant(of: birthdayRow, matching: find.byType(DateTile)),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  return [
    for (final text in tester.widgetList<RichText>(
      find.descendant(of: birthdayRow, matching: find.byType(RichText)),
    ))
      if (!tile.contains(text)) text.text.toPlainText(),
  ];
}

void main() {
  testWidgets('MvpHome: the next birthday sits among Coming up\'s events by '
      'its day, "Jordan\'s birthday", "Tuesday · in 17 days", its tile '
      'sunny', (tester) async {
    final world = birthdayWorld(born: {jordan: december(15)});
    await pumpHome(tester, world);

    expect(comingUpOrder(tester), [
      'Pizza + Mario Kart',
      'Holiday party',
      'birthday',
    ]);
    expect(birthdayWords(tester), [
      strings.homeBirthdayTitle('Jordan'),
      strings.homeBirthdayDetail(
        december(15).toDateTime(),
        strings.birthdayCountdownAfter(17),
      ),
    ]);
    expect(strings.homeBirthdayTitle('Jordan'), 'Jordan’s birthday');
    expect(birthdayWords(tester).last, 'Tuesday · in 17 days');
    final tile = tester.widget<DateTile>(
      find.descendant(of: birthdayRow, matching: find.byType(DateTile)),
    );
    expect(tile.state, DateTileState.birthday);
    expect(tile.day, december(15));
  });

  testWidgets('one row, and it is a reminder: no button, no chip, no '
      'choices, and a tap opens nothing', (tester) async {
    final world = birthdayWorld(born: {jordan: december(15)});
    await pumpHome(tester, world);

    expect(birthdayRow, findsOneWidget);
    for (final part in [AppButton, AppChip, AppChoice<RsvpResponse>]) {
      expect(
        find.descendant(of: birthdayRow, matching: find.byType(part)),
        findsNothing,
      );
    }
    await tester.tap(birthdayRow);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen).hitTestable(), findsOneWidget);
    // The two events after Up next still show: the birthday is one more.
    expect(find.byType(ComingUpCard), findsNWidgets(2));
  });

  testWidgets('a birthday before the next events comes first', (tester) async {
    final world = birthdayWorld(born: {alex: december(1)});
    await pumpHome(tester, world);

    expect(comingUpOrder(tester), [
      'birthday',
      'Pizza + Mario Kart',
      'Holiday party',
    ]);
    expect(birthdayWords(tester).first, 'Alex’s birthday');
  });

  testWidgets('a birthday on an event\'s day comes after the event', (
    tester,
  ) async {
    final world = birthdayWorld(born: {riley: december(3)});
    await pumpHome(tester, world);

    expect(comingUpOrder(tester), [
      'Pizza + Mario Kart',
      'birthday',
      'Holiday party',
    ]);
  });

  testWidgets('your own birthday: "Your birthday"', (tester) async {
    final world = birthdayWorld(born: {sam: december(5)});
    await pumpHome(tester, world);

    expect(birthdayWords(tester).first, strings.homeBirthdayYours);
    expect(strings.homeBirthdayYours, 'Your birthday');
  });

  testWidgets('today and tomorrow say so', (tester) async {
    final world = birthdayWorld(born: {jordan: saturday});
    await pumpHome(tester, world);
    expect(birthdayWords(tester).last, 'Saturday · today');
    expect(comingUpOrder(tester).first, 'birthday');
  });

  testWidgets('with only Up next, the birthday is Coming up on its own', (
    tester,
  ) async {
    final world = birthdayWorld(
      born: {jordan: december(15)},
      events: [('Friendsgiving', saturday)],
    );
    await pumpHome(tester, world);

    expect(onHome(strings.homeComingUp), findsOneWidget);
    expect(comingUpOrder(tester), ['birthday']);
  });

  testWidgets('a birthday 30 days away still shows, last; never a year', (
    tester,
  ) async {
    // Nov 28 and 30 days is Dec 28.
    final world = birthdayWorld(born: {jordan: december(28)});
    await pumpHome(tester, world);

    expect(comingUpOrder(tester), [
      'Pizza + Mario Kart',
      'Holiday party',
      'birthday',
    ]);
    expect(birthdayWords(tester), [
      strings.homeBirthdayTitle('Jordan'),
      'Monday · in 30 days',
    ]);
    expect(find.textContaining('2026'), findsNothing);
  });

  testWidgets('a birthday 31 days away doesn\'t show', (tester) async {
    final world = birthdayWorld(born: {jordan: december(29)});
    await pumpHome(tester, world);

    expect(birthdayRow, findsNothing);
    expect(comingUpOrder(tester), ['Pizza + Mario Kart', 'Holiday party']);
  });

  testWidgets('the next birthday doesn\'t show past 30 days, however soon '
      'it is among the group: Sam\'s, in 43 days, is left to Crew', (
    tester,
  ) async {
    // Sam, Jan 10, is the next of the test people's own birthdays.
    final world = birthdayWorld();
    await pumpHome(tester, world);

    expect(birthdayRow, findsNothing);
    expect(find.textContaining('in 43 days'), findsNothing);
  });

  testWidgets('with only Up next and no birthday within 30 days, there is '
      'no Coming up', (tester) async {
    final world = birthdayWorld(events: [('Friendsgiving', saturday)]);
    await pumpHome(tester, world);

    expect(onHome(strings.homeComingUp), findsNothing);
    expect(birthdayRow, findsNothing);
  });

  testWidgets('across a year end: on Dec 20, Jan 19 is within 30 days and '
      'Jan 20 is not', (tester) async {
    for (final (born, shows) in [
      (const CalendarDay(2027, 1, 19), true),
      (const CalendarDay(2027, 1, 20), false),
    ]) {
      final world = birthdayWorld(
        // Sam's own Jan 10 moves to summer, out of the way.
        born: {jordan: born, sam: const CalendarDay(2027, 7, 1)},
        events: [('Cookie swap', december(21)), ('New Year', december(31))],
      );
      world.clock.current = FakeTimeZone.central.momentAt(
        december(20),
        const ClockTime(12, 0),
      );
      await pumpHome(tester, world);

      expect(birthdayRow, shows ? findsOneWidget : findsNothing);
      if (shows) {
        expect(comingUpOrder(tester), ['New Year', 'birthday']);
        expect(birthdayWords(tester).last, 'Tuesday · in 30 days');
        expect(find.textContaining('2027'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });
}
