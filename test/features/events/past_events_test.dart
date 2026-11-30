// The Events tab's Past view (MvpEventsPast; Sprint 5): the Upcoming |
// Past switch, past split from upcoming by `ends_at` on a fake clock,
// month headings newest first, "N went" with guests, cancelled ones, and
// the empty, loading and couldn't-load states, through the real app.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_sections.dart';
import 'package:rounds/features/events/event_summary.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/events/events_skeleton.dart';
import 'package:rounds/features/events/events_view.dart';
import 'package:rounds/features/events/past_event_card.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../home/home_support.dart';
import 'events_support.dart';

/// A day in [month] of 2026.
CalendarDay in2026(int month, int day) => CalendarDay(2026, month, day);

/// The board's past events (MvpEventsPast), and one still to come.
EventsWorld pastWorld() {
  final world = EventsWorld.of(sam, [sam, jordan, alex, riley, testPeople[4]]);
  final bonfire = world.add(
    'Bonfire night',
    central(in2026(10, 17), 19),
    answers: {sam: RsvpResponse.going, jordan: RsvpResponse.going},
  );
  world.events.putAnswer(bonfire, alex.id, RsvpResponse.going, guests: 2);
  world
    ..add(
      'Lake day',
      central(in2026(10, 3), 11),
      answers: {riley: RsvpResponse.going},
    )
    ..add('Cabin weekend', central(in2026(9, 19), 16))
    ..add(
      'Labor Day cookout',
      central(in2026(9, 7), 13),
      answers: {jordan: RsvpResponse.going, alex: RsvpResponse.maybe},
    )
    ..add('Pizza + Mario Kart', central(december(3), 19));
  return world;
}

/// Taps Past on the switch.
Future<void> openPast(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AppViewSwitch<EventsView>),
      matching: find.text(strings.eventsViewPast),
    ),
  );
  await tester.pumpAndSettle();
}

/// The Past cards' titles, top to bottom.
List<String> pastTitles(WidgetTester tester) => [
  for (final card in tester.widgetList<PastEventCard>(
    find.byType(PastEventCard),
  ))
    card.summary.event.title,
];

Finder pastCardOf(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(PastEventCard));

void main() {
  setUpAll(loadRoboto);

  test('past events go under their months, newest month first', () {
    EventSummary at(CalendarDay day) => EventSummary(
      event: Event(
        id: day.isoDate,
        groupId: 'g',
        creatorId: sam.id,
        title: day.isoDate,
        start: central(day, 12),
        endsAt: DateTime.utc(day.year, day.month, day.day + 1, 6),
        secretSanta: false,
        createdAt: DateTime.utc(2025),
      ),
      myAnswer: null,
      goingCount: 0,
      maybeCount: 0,
      noCount: 0,
      goingIds: const [],
    );
    final sections = pastSections([
      at(in2026(10, 17)),
      at(in2026(10, 3)),
      at(in2026(9, 19)),
      at(const CalendarDay(2025, 12, 31)),
    ], zone: FakeTimeZone.central);
    expect(
      [for (final section in sections) section.month],
      [in2026(10, 1), in2026(9, 1), const CalendarDay(2025, 12, 1)],
    );
    expect(
      [
        for (final section in sections)
          [for (final e in section.events) e.event.title],
      ],
      [
        ['2026-10-17', '2026-10-03'],
        ['2026-09-19'],
        ['2025-12-31'],
      ],
    );
    expect(sections.every((section) => !section.isThisWeek), isTrue);
  });

  testWidgets('the switch sits under the bar on Upcoming; Past lists the '
      'events whose day is over, newest first, under their months '
      '(MvpEventsPast)', (tester) async {
    final world = pastWorld();
    await world.openEvents(tester);
    expect(onEvents('Pizza + Mario Kart'), findsOneWidget);
    expect(onEvents('Bonfire night'), findsNothing);

    await openPast(tester);
    expect(
      tester
          .widget<AppViewSwitch<EventsView>>(
            find.byType(AppViewSwitch<EventsView>),
          )
          .picked,
      EventsView.past,
    );
    expect(pastTitles(tester), [
      'Bonfire night',
      'Lake day',
      'Cabin weekend',
      'Labor Day cookout',
    ]);
    expect(onEvents('Pizza + Mario Kart'), findsNothing);
    // OCTOBER over Bonfire night, SEPTEMBER over Cabin weekend.
    final october = tester.getRect(onEvents('OCTOBER'));
    final september = tester.getRect(onEvents('SEPTEMBER'));
    expect(october.bottom, lessThan(tester.getRect(onEvents('Lake day')).top));
    expect(
      september.top,
      greaterThan(tester.getRect(onEvents('Lake day')).top),
    );
    expect(
      september.bottom,
      lessThan(tester.getRect(onEvents('Cabin weekend')).top),
    );
    // The read asked for what is over at the clock's now, capped.
    expect(world.events.pastAsked.last.now, world.clock.now());
    expect(world.events.pastAsked.last.limit, pastEventsShown);
  });

  testWidgets('each card has the Past tile and "N went", guests counted; '
      'nobody went: no line; no money words yet', (tester) async {
    await pastWorld().openEvents(tester);
    await openPast(tester);
    final bonfire = pastCardOf('Bonfire night');
    // Sam, Jordan, and Alex with 2 guests.
    expect(
      find.descendant(of: bonfire, matching: find.text('5 went')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: pastCardOf('Lake day'),
        matching: find.text('1 went'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: pastCardOf('Cabin weekend'),
        matching: find.textContaining('went'),
      ),
      findsNothing,
    );
    final tile = tester.widget<DateTile>(
      find.descendant(of: bonfire, matching: find.byType(DateTile)),
    );
    expect((tile.state, tile.day), (DateTileState.past, in2026(10, 17)));
    expect(
      find.descendant(of: bonfire, matching: find.text('OCT')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: bonfire, matching: find.byType(AppChip)),
      findsNothing,
    );
    expect(onEvents('all settled'), findsNothing);
  });

  testWidgets('an event crossing the end of its day moves to Past at the '
      'next refresh (decision 8)', (tester) async {
    final world = pastWorld();
    world.add('Brunch', central(saturday, 10));
    await world.openEvents(tester);
    // Earlier today: still upcoming until its day is over.
    expect(onEvents('Brunch'), findsOneWidget);

    world.clock.current = FakeTimeZone.central.momentAt(
      in2026(11, 29),
      const ClockTime(12, 0),
    );
    await tester.fling(
      find.byType(CustomScrollView).last,
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(onEvents('Brunch'), findsNothing);

    await openPast(tester);
    expect(pastTitles(tester).first, 'Brunch');
  });

  testWidgets('a cancelled past event stays, struck through, with its chip', (
    tester,
  ) async {
    final world = pastWorld();
    world.events.addEvent(
      groupId: world.groupId,
      creatorId: jordan.id,
      title: 'Trivia night',
      start: central(in2026(10, 10), 19),
      cancelled: true,
    );
    await world.openEvents(tester);
    await openPast(tester);
    final card = pastCardOf('Trivia night');
    expect(card, findsOneWidget);
    final title = tester.widget<Text>(
      find.descendant(of: card, matching: find.text('Trivia night')),
    );
    expect(title.style?.decoration, TextDecoration.lineThrough);
    expect(
      find.descendant(
        of: card,
        matching: find.text(strings.eventChipCancelled),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text(strings.eventCardCancelledBy('Jordan')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('no past event yet: words that say when one shows, and no '
      'button', (tester) async {
    final world = EventsWorld.of(sam, [sam, jordan])
      ..add('Pizza + Mario Kart', central(december(3), 19));
    await world.openEvents(tester);
    await openPast(tester);
    expect(onEvents(strings.eventsPastEmptyTitle), findsOneWidget);
    expect(onEvents(strings.eventsPastEmptyMessage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EmptyState),
        matching: find.byType(AppButton),
      ),
      findsNothing,
    );
  });

  testWidgets('Past loads with the skeleton after the quiet wait', (
    tester,
  ) async {
    final world = pastWorld();
    await world.openEvents(tester);
    world.events.hold = Completer<void>();
    await tester.tap(
      find.descendant(
        of: find.byType(AppViewSwitch<EventsView>),
        matching: find.text(strings.eventsViewPast),
      ),
    );
    await tester.pump();
    await tester.pump(LoadingTiming.quietFor);
    expect(find.byType(EventsSkeleton), findsOneWidget);
    world.events.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(EventsSkeleton), findsNothing);
    expect(pastTitles(tester), hasLength(4));
  });

  testWidgets('a failed load of Past shows the error state; Try again loads '
      'it', (tester) async {
    final world = pastWorld();
    await world.openEvents(tester);
    world.events.pastError = const EventsFailure(EventsProblem.unreachable);
    await openPast(tester);
    expect(onEvents(strings.eventsLoadFailedTitle), findsOneWidget);
    world.events.pastError = null;
    await tester.tap(onEvents(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(pastTitles(tester), hasLength(4));
  });

  testWidgets('the switch stays on Past when the tab is left and come back '
      'to', (tester) async {
    await pastWorld().openEvents(tester);
    await openPast(tester);
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    expect(pastTitles(tester), hasLength(4));
  });
}
