// Sprint 5's "Done when", walked through the real app on fakes, the test
// one fake server, the clock and time zones set:
//
//   1. "An event set to repeat every week has its next one a week later,
//      made after the first ends." Sam makes it on his phone with Repeats
//      Every week. While its day goes on the server makes nothing; once
//      its day is over it makes the next, a week on at the same time of day
//      (8 PM on Sam's Central phone, 9 PM on Jordan's Eastern one), which
//      Jordan's phone shows after a pull down. "At the same clock time
//      across a daylight-saving change" is the server's, and fixed-offset
//      fake zones have none: supabase/tests/make_next_repeats_test.sql and
//      test/local_stack/weekly_repeat_local_stack_test.dart (the real
//      repository, the real server's function, across Mar 14, 2027).
//   2. "Going with 2 guests counts as 3, and shows on a second phone
//      without a pull down." Jordan goes with 2; Riley's phone, open on the
//      event, reads 3 going with no pull down once the server announces it
//      (Realtime on the real stack: test/local_stack/
//      live_answers_local_stack_test.dart).
//   3. "A cancelled event reads struck through with its chip for every
//      member, and can't be answered." Sam cancels from More; Riley and
//      Jordan, who had it open before, read it struck through with
//      Cancelled and no choices; the server refuses their answer.
//   4. "An event that has ended moves to Past, and Do it again opens the
//      form filled in." The clock passes the event's day; Jordan's phone
//      moves it to Past after a pull down, and Do it again opens Create
//      with its name, place and note and no day.
//
// The address opening the maps chooser (line 5) and the Home card answer
// (line 6) are walked through the real app by event/directions_test.dart
// and home/home_coming_up_test.dart; the phone's own chooser is a phone
// step.
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import '../event/bringing_anyone_test.dart' show more;
import '../event/event_test_kit.dart'
    show answer, counts, moreButton, onEvent, rsvp;
import '../event_form/event_form_support.dart'
    show
        createScreen,
        fillWhere,
        mainButton,
        nameField,
        noteField,
        tapShown,
        textIn,
        type;
import '../event_form/repeats_sheet_test.dart'
    show closeSheet, repeatsRow, tile;
import '../home/home_support.dart' show onHome;
import 'events_support.dart' show cardOf, cardTitles, onEvents;
import 'past_events_test.dart' show openPast, pastTitles;
import 'swap_walk_test.dart'
    show openTab, pick8pm, pickDecember19, pullDown, sam, jordan, sevenPhones;

/// A cancel's words on a card or page, from the event strings.
TextDecoration? decorationOf(WidgetTester tester, Finder within, String text) =>
    tester
        .renderObject<RenderParagraph>(
          find.descendant(of: within, matching: find.text(text)),
        )
        .text
        .style
        ?.decoration;

final bothPlatforms = TargetPlatformVariant({
  TargetPlatform.iOS,
  TargetPlatform.android,
});

bool get onIphone => defaultTargetPlatform == TargetPlatform.iOS;

/// The server's moment at [hour]:[minute] on Dec [day] in Central.
DateTime centralOn(int day, int hour, [int minute = 0]) => FakeTimeZone.central
    .momentAt(CalendarDay(2026, 12, day), ClockTime(hour, minute));

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testWidgets(
    'line 1: Sam makes an event repeating every week; nothing new while its '
    'day goes on; after it the next is a week later at the same time, on '
    'Jordan\'s phone too',
    (tester) async {
      final (:server, :sams, :jordans, centrals: _) = sevenPhones();
      await server.restart(tester, jordans);
      await openTab(tester, strings.tabEvents);
      expect(onEvents(strings.eventsEmptyTitle), findsOneWidget);

      await server.restart(tester, sams);
      await tapShown(
        tester,
        find.widgetWithText(AppButton, strings.homeNewStart).first,
      );
      expect(createScreen, findsOneWidget);
      await type(tester, nameField, 'Weekly walk');
      await pickDecember19(tester);
      await pick8pm(tester);
      await fillWhere(tester, place: 'The park');
      await tapShown(tester, repeatsRow);
      await tester.tap(tile('Every week'));
      await tester.pumpAndSettle();
      await closeSheet(tester);
      await tapShown(tester, mainButton);

      final first = server.events.created.single;
      expect(first.draft.repeat, EventRepeat.weekly);
      expect(first.zoneName, 'America/Chicago');

      // Dec 19, 3 PM: its day goes on. The server makes nothing.
      server.clock.current = centralOn(19, 15);
      expect(server.events.makeNextRepeats(), isEmpty);

      // Dec 20, 12:15 AM: its day is over. One next event, a week on.
      server.clock.current = centralOn(20, 0, 15);
      final made = server.events.makeNextRepeats();
      expect(made, hasLength(1));
      final next = server.events.eventWith(made.single)!;
      expect(next.title, 'Weekly walk');
      expect(next.placeName, 'The park');
      expect(next.creatorId, sam.id);
      expect(next.repeat, EventRepeat.weekly);
      expect(next.start, StartsAt(centralOn(26, 20)));
      expect(
        server.events.makeNextRepeats(),
        isEmpty,
        reason: 'run again, it makes nothing',
      );

      // Jordan's phone, on Eastern: it shows the next at 9 PM after a pull
      // down, and no longer the first.
      await server.show(tester, jordans);
      await pullDown(tester, find.byType(EventsScreen));
      expect(cardTitles(tester), ['Weekly walk']);
      expect(onEvents('9 PM · The park'), findsOneWidget);
      await tester.tap(cardOf('Weekly walk'));
      await tester.pumpAndSettle();
      expect(onEvent(find.text('Sat, Dec 26 · 9 PM')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: bothPlatforms,
  );

  testWidgets(
    'line 2: Jordan goes with 2 guests, 3 people; Riley\'s phone, already '
    'open on the event, shows 3 going with no pull down',
    (tester) async {
      final (:server, :sams, :jordans, :centrals) = sevenPhones();
      final id = server.events.addEvent(
        groupId: server.groupId,
        creatorId: sam.id,
        title: 'Friendsgiving',
        start: StartsAt(centralOn(5, 19)),
        placeName: 'Sam’s Place',
        dayZone: FakeTimeZone.central,
      );
      final riley = centrals.firstWhere((p) => p.person.firstName == 'Riley');

      await server.restart(tester, riley);
      await openTab(tester, strings.tabEvents);
      await tester.tap(cardOf('Friendsgiving'));
      await tester.pumpAndSettle();
      expect(counts(0, 0, 7), findsOneWidget);

      await server.restart(tester, jordans);
      await openTab(tester, strings.tabEvents);
      await tester.tap(cardOf('Friendsgiving'));
      await tester.pumpAndSettle();
      await answer(tester, strings.eventRsvpGoing);
      await more(tester);
      await more(tester);
      expect(counts(3, 0, 6), findsOneWidget);
      expect(server.events.guestsTo(id), {jordan.id: 2});
      // Realtime tells the group's phones: here, the fake's announce.
      server.events.announce(id);
      await tester.pumpAndSettle();

      await server.show(tester, riley);
      expect(counts(3, 0, 6), findsOneWidget);
      expect(rsvp(tester).picked, isNull, reason: 'Riley has not answered');
      expect(tester.takeException(), isNull);
    },
    variant: bothPlatforms,
  );

  testWidgets(
    'line 3: Sam cancels; Riley and Jordan read it struck through with its '
    'chip and no choices, and the server refuses their answers',
    (tester) async {
      final (:server, :sams, :jordans, :centrals) = sevenPhones();
      final id = server.events.addEvent(
        groupId: server.groupId,
        creatorId: sam.id,
        title: 'Friendsgiving',
        start: StartsAt(centralOn(5, 19)),
        placeName: 'Sam’s Place',
        dayZone: FakeTimeZone.central,
      );
      final riley = centrals.firstWhere((p) => p.person.firstName == 'Riley');

      // Both members have the event open before the cancel.
      await server.restart(tester, riley);
      await openTab(tester, strings.tabEvents);
      expect(cardTitles(tester), ['Friendsgiving']);
      await server.restart(tester, jordans);
      await openTab(tester, strings.tabEvents);
      await tester.tap(cardOf('Friendsgiving'));
      await tester.pumpAndSettle();
      expect(rsvp(tester).picked, isNull);

      // Sam opens it, and cancels from More after being asked.
      await server.restart(tester, sams);
      await openTab(tester, strings.tabEvents);
      await tester.tap(cardOf('Friendsgiving'));
      await tester.pumpAndSettle();
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventCancel));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventCancelConfirm));
      await tester.pumpAndSettle();
      expect(server.events.eventWith(id)!.isCancelled, isTrue);

      // Riley, on the Events tab: after a pull down, struck through, with
      // its chip, and a Home with no plans.
      await server.show(tester, riley);
      await pullDown(tester, find.byType(EventsScreen));
      final card = cardOf('Friendsgiving');
      expect(
        decorationOf(tester, card, 'Friendsgiving'),
        TextDecoration.lineThrough,
      );
      expect(
        tester
            .widget<AppChip>(
              find.descendant(of: card, matching: find.byType(AppChip)),
            )
            .label,
        strings.eventChipCancelled,
      );
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        onEvent(find.text(strings.eventCancelledBanner('Sam'))),
        findsOneWidget,
      );
      expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
      await expectLater(
        server.events.answer(
          id,
          personId: riley.person.id,
          response: RsvpResponse.going,
        ),
        throwsA(
          isA<EventsFailure>().having(
            (failure) => failure.problem,
            'problem',
            EventsProblem.cancelled,
          ),
        ),
      );

      // Jordan, with the page open: it reads cancelled after a refresh,
      // with no choices, and Home has no Up next.
      await server.show(tester, jordans);
      await pullDown(tester, onEvent(find.byType(Scrollable)).first);
      expect(
        onEvent(find.text(strings.eventCancelledBanner('Sam'))),
        findsOneWidget,
      );
      expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
      // Home, loaded before the cancel, is read again by a pull down.
      await openTab(tester, strings.tabHome);
      await pullDown(tester, find.byType(UpNextCard));
      expect(find.byType(UpNextCard), findsNothing);
      expect(onHome(strings.homeNewGetStarted), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: bothPlatforms,
  );

  testWidgets(
    'line 4: once its day is over the event moves to Past on Jordan\'s '
    'phone, and Do it again opens Create filled in, with no day',
    (tester) async {
      final (:server, :sams, :jordans, centrals: _) = sevenPhones();
      server.events.addEvent(
        groupId: server.groupId,
        creatorId: sam.id,
        title: 'Bonfire night',
        start: StartsAt(centralOn(5, 19)),
        placeName: 'Sam’s backyard',
        address: '9 Elm Road',
        note: 'Bring a blanket.',
        // Sam made it in Central, so its day ends at midnight there.
        dayZone: FakeTimeZone.central,
      );
      await server.restart(tester, jordans);
      await openTab(tester, strings.tabEvents);
      expect(cardTitles(tester), ['Bonfire night']);

      // The event's day is over at midnight Central.
      server.clock.current = centralOn(6, 0, 30);
      await pullDown(tester, find.byType(EventsScreen));
      expect(find.byType(EventsScreen), findsOneWidget);
      expect(cardTitles(tester), isEmpty);
      await openPast(tester);
      expect(pastTitles(tester), ['Bonfire night']);

      await tester.tap(onEvents('Bonfire night'));
      await tester.pumpAndSettle();
      expect(onEvent(find.text(strings.pastEventChip)), findsOneWidget);
      await tester.ensureVisible(
        onEvent(find.text(strings.pastEventDoItAgain)),
      );
      await tester.tap(onEvent(find.text(strings.pastEventDoItAgain)));
      await tester.pumpAndSettle();

      expect(createScreen, findsOneWidget);
      expect(find.byType(NewEventScreen), findsOneWidget);
      expect(textIn(tester, nameField), 'Bonfire night');
      expect(textIn(tester, noteField), 'Bring a blanket.');
      expect(find.text('Sam’s backyard'), findsWidgets);
      // No day yet: Send is waiting on one.
      expect(
        tester.widget<AppButton>(mainButton).onPressed,
        isNull,
        reason: 'the day is picked fresh',
      );
      expect(tester.takeException(), isNull);
    },
    variant: bothPlatforms,
  );
}
