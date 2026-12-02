// Birthdays on the Events tab's Upcoming (Caleb, Dec 2: Sprint 9's phone
// finding 8): each birthday from today to 30 days on, on this phone's
// calendar, among the events by its day, as Home's birthday row draws it
// (the sunny tile, "Jordan's birthday" or "Your birthday", and the day
// line), with no RSVP, no chip, and nothing to open. A birthday shows in
// place of "No plans yet" when the group has no events. Today is noon on
// Sat, Nov 28 in Central, unless a test moves it.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_card.dart';
import 'package:rounds/features/events/event_section_label.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/home_birthday_row.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_events_repository.dart';
import '../home/home_birthday_test.dart' show birthdayWorld, pumpHome;
import '../home/home_support.dart';
import 'events_support.dart';

/// The birthday rows on the Events tab.
Finder get eventsBirthdays => find.descendant(
  of: find.byType(EventsScreen),
  matching: find.byType(HomeBirthdayRow),
);

/// Upcoming, top to bottom: each section's words, each event's title, and
/// "birthday: " and the first name for each birthday row.
List<String> upcomingOrder(WidgetTester tester) {
  double top(Element element) =>
      tester.getTopLeft(find.byElementPredicate((e) => e == element)).dy;
  final within = find.byType(EventsScreen);
  final rows = <(double, String)>[
    for (final element
        in find
            .descendant(of: within, matching: find.byType(EventSectionLabel))
            .evaluate())
      (top(element), (element.widget as EventSectionLabel).text),
    for (final element
        in find
            .descendant(of: within, matching: find.byType(EventCard))
            .evaluate())
      (top(element), (element.widget as EventCard).summary.event.title),
    for (final element in eventsBirthdays.evaluate())
      (
        top(element),
        'birthday: ${(element.widget as HomeBirthdayRow).birthday.member.firstName}',
      ),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final row in rows) row.$2];
}

/// The words the Events tab's birthday row shows beside its date tile.
List<String> birthdayWords(WidgetTester tester) {
  final tile = tester
      .widgetList<RichText>(
        find.descendant(
          of: find.descendant(
            of: eventsBirthdays,
            matching: find.byType(DateTile),
          ),
          matching: find.byType(RichText),
        ),
      )
      .toSet();
  return [
    for (final text in tester.widgetList<RichText>(
      find.descendant(of: eventsBirthdays, matching: find.byType(RichText)),
    ))
      if (!tile.contains(text)) text.text.toPlainText(),
  ];
}

/// Pumps [world]'s app and opens the Events tab.
Future<void> openEventsTab(
  WidgetTester tester,
  ({FakeAuth auth, HomeCrew crew, FakeEventsRepository events, FakeClock clock})
  world,
) async {
  await pumpHome(tester, world);
  await tester.tap(tabBarLabel(strings.tabEvents));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a birthday within 30 days sits among the events by its day, '
      'as Home\'s row draws it, its tile sunny', (tester) async {
    final world = birthdayWorld(born: {jordan: december(15)});
    await openEventsTab(tester, world);

    expect(upcomingOrder(tester), [
      strings.eventsThisWeek,
      'Friendsgiving',
      strings.eventsMonth(december(1).toDateTime()),
      'Pizza + Mario Kart',
      'Holiday party',
      'birthday: Jordan',
      'Secret Santa swap',
    ]);
    expect(birthdayWords(tester), [
      'Jordan’s birthday',
      'Tuesday · in 17 days',
    ]);
    final tile = tester.widget<DateTile>(
      find.descendant(of: eventsBirthdays, matching: find.byType(DateTile)),
    );
    expect(tile.state, DateTileState.birthday);
    expect(tile.day, december(15));
  });

  testWidgets('it has no RSVP and no chip, and a tap opens nothing', (
    tester,
  ) async {
    final world = birthdayWorld(born: {jordan: december(15)});
    await openEventsTab(tester, world);

    for (final part in [AppButton, AppChip, AppChoice<RsvpResponse>]) {
      expect(
        find.descendant(of: eventsBirthdays, matching: find.byType(part)),
        findsNothing,
      );
    }
    await tester.ensureVisible(eventsBirthdays);
    await tester.tap(eventsBirthdays);
    await tester.pumpAndSettle();
    expect(find.byType(EventsScreen).hitTestable(), findsOneWidget);
    expect(eventsBirthdays.hitTestable(), findsOneWidget);
  });

  testWidgets('it sits apart from the cards as they sit apart: space-2', (
    tester,
  ) async {
    final world = birthdayWorld(born: {jordan: december(15)});
    await openEventsTab(tester, world);

    Rect cardRect(String title) => tester.getRect(
      find.ancestor(of: find.text(title), matching: find.byType(EventCard)),
    );
    final row = tester.getRect(eventsBirthdays);
    expect(row.top - cardRect('Holiday party').bottom, AppSpacing.space2);
    expect(cardRect('Secret Santa swap').top - row.bottom, AppSpacing.space2);
    expect(row.left, cardRect('Holiday party').left);
    expect(row.right, cardRect('Holiday party').right);
  });

  testWidgets('30 days away shows; 31 days away doesn\'t', (tester) async {
    final world = birthdayWorld(
      born: {jordan: december(28), alex: december(29)},
    );
    await openEventsTab(tester, world);

    expect(upcomingOrder(tester).sublist(5), [
      'Secret Santa swap',
      'birthday: Jordan',
    ]);
    expect(birthdayWords(tester).last, 'Monday · in 30 days');
    expect(find.textContaining('Alex’s birthday'), findsNothing);
  });

  testWidgets('a birthday today is under This week, after an event that '
      'day, and says today', (tester) async {
    final world = birthdayWorld(born: {jordan: saturday});
    await openEventsTab(tester, world);

    expect(upcomingOrder(tester).take(3), [
      strings.eventsThisWeek,
      'Friendsgiving',
      'birthday: Jordan',
    ]);
    expect(birthdayWords(tester).last, 'Saturday · today');
  });

  testWidgets('your own birthday reads "Your birthday"; two on one day go '
      'by name', (tester) async {
    final world = birthdayWorld(
      born: {sam: december(5), riley: december(5), alex: december(5)},
    );
    await openEventsTab(tester, world);

    expect(upcomingOrder(tester).sublist(3, 6), [
      'Pizza + Mario Kart',
      'birthday: Alex',
      'birthday: Riley',
    ]);
    expect(upcomingOrder(tester)[6], 'birthday: Sam');
    expect(find.text(strings.homeBirthdayYours), findsOneWidget);
  });

  testWidgets('across a year end: on Dec 20, Jan 19 shows under January and '
      'Jan 20 doesn\'t; the row never shows a year', (tester) async {
    final world = birthdayWorld(
      born: {
        jordan: const CalendarDay(2027, 1, 19),
        alex: const CalendarDay(2027, 1, 20),
        // Sam's own Jan 10 moves to summer, out of the way.
        sam: const CalendarDay(2027, 7, 1),
      },
      events: [('Cookie swap', december(21)), ('New Year', december(31))],
    );
    world.clock.current = FakeTimeZone.central.momentAt(
      december(20),
      const ClockTime(12, 0),
    );
    await openEventsTab(tester, world);

    expect(upcomingOrder(tester), [
      strings.eventsThisWeek,
      'Cookie swap',
      strings.eventsMonth(december(1).toDateTime()),
      'New Year',
      strings.eventsMonthOfYear(DateTime.utc(2027)),
      'birthday: Jordan',
    ]);
    expect(birthdayWords(tester), [
      'Jordan’s birthday',
      'Tuesday · in 30 days',
    ]);
    expect(
      find.descendant(
        of: eventsBirthdays,
        matching: find.textContaining('2027'),
      ),
      findsNothing,
    );
  });

  testWidgets('with no events, a birthday within 30 days shows in place of '
      '"No plans yet"', (tester) async {
    final world = birthdayWorld(born: {jordan: december(15)}, events: []);
    await openEventsTab(tester, world);

    expect(find.text(strings.eventsEmptyTitle), findsNothing);
    expect(upcomingOrder(tester), [
      strings.eventsMonth(december(1).toDateTime()),
      'birthday: Jordan',
    ]);
  });

  testWidgets('with no events and no birthday within 30 days, "No plans '
      'yet" shows', (tester) async {
    final world = birthdayWorld(events: []);
    await openEventsTab(tester, world);

    expect(find.text(strings.eventsEmptyTitle), findsOneWidget);
    expect(eventsBirthdays, findsNothing);
  });

  testWidgets('Sam\'s birthday in 43 days stays off the list', (tester) async {
    final world = birthdayWorld();
    await openEventsTab(tester, world);

    expect(eventsBirthdays, findsNothing);
  });
}
