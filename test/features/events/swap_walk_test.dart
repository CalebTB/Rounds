// Sprint 2's "Done when", walked through the real screens on fakes, the
// seven test people each on a phone of their own (test/support/
// friend_phones.dart) on one fake server:
//
//   1. "One test person creates the swap as an event with Secret Santa on,
//      and every other test person sees it after a pull down." Every
//      other phone has loaded before the swap exists, and still shows no
//      plans until it is pulled down.
//   2. "A phone set to Eastern shows 9 PM for an event made at 8 PM
//      Central." Sam's phone is on Central and Jordan's on Eastern: 9 PM
//      on Jordan's Up next, his Events card and the event page; 8 PM on
//      the phones on Central.
//   3. "An RSVP saves at once, survives a restart, and can be changed."
//      Jordan's app is opened from scratch again after each answer.
//   4. "Only the person who made the event sees Edit." Sam's page has
//      More, and Edit event in it. Since Sprint 5 everyone's page has
//      More, for Add to calendar; a member's menu has no Edit event
//      (event_screen_test.dart).
//
// Sam makes the swap from Home's Start, on iPhone's wheels and on
// Android's own pickers. The clock is set (noon on Saturday, Nov 28 in
// Central) and each phone's zone is a fake one.
//
// The fifth line, "A test person outside the group can't read the event or
// its replies", is the server's rule: supabase/tests/events_access_test.sql
// and test/local_stack/events_flow_local_stack_test.dart. On fakes, the
// event page's "an event in a group you're not in reads as not there"
// (test/features/event/event_screen_test.dart).
//
// The same requests against the real server: test/local_stack/
// events_flow_local_stack_test.dart. Each screen's own details are in its
// folder's tests.
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/home/up_next_card.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import '../../support/real_font.dart';
import '../../support/wheels.dart';
import '../event/event_test_kit.dart' show moreButton, onEvent, rsvp;
import '../event_form/event_form_support.dart'
    show
        createScreen,
        dateRow,
        editScreen,
        fillWhere,
        locationOf,
        mainButton,
        nameField,
        pickTimeOnAndroid,
        santaSwitch,
        tapShown,
        textIn,
        timeRow,
        type,
        valueOf;
import '../home/home_support.dart' show onHome;
import 'events_support.dart' show cardOf, cardTitles, onEvents;

final sam = testPeople[0];
final jordan = testPeople[1];

/// The swap as Sam types it.
const swap = 'Secret Santa swap';
const samsPlace = 'Sam’s Place';

/// The id Sam's phone picks for the swap when Create opens.
const swapId = 'the-swap';

/// Noon on Saturday, Nov 28, 2026 in Central: the server's clock and every
/// phone's.
FakeClock centralNoon() => FakeClock(
  FakeTimeZone.central.momentAt(
    const CalendarDay(2026, 11, 28),
    const ClockTime(12, 0),
  ),
);

/// 8 PM on Saturday, Dec 19 in Central, as the server stores it: 02:00 UTC
/// the next day.
final swapMoment = DateTime.utc(2026, 12, 20, 2);

bool get onIphone => defaultTargetPlatform == TargetPlatform.iOS;

/// The seven phones: Sam's on Central, Jordan's on Eastern, the other five
/// on Central.
({
  FriendPhones server,
  FriendPhone sams,
  FriendPhone jordans,
  List<FriendPhone> centrals,
})
sevenPhones() {
  final server = FriendPhones(clock: centralNoon());
  return (
    server: server,
    sams: FriendPhone(sam, FakeTimeZone.central, ids: FakeIdMaker([swapId])),
    jordans: FriendPhone(jordan, FakeTimeZone.eastern),
    centrals: [
      for (final person in testPeople.skip(2))
        FriendPhone(person, FakeTimeZone.central),
    ],
  );
}

/// Pulls [from]'s screen down far enough to refresh.
Future<void> pullDown(WidgetTester tester, Finder from) async {
  await tester.fling(from, const Offset(0, 500), 1000);
  await tester.pumpAndSettle();
}

/// The Up next card's chip.
AppChip upNextChip(WidgetTester tester) => tester.widget<AppChip>(
  find.descendant(of: find.byType(UpNextCard), matching: find.byType(AppChip)),
);

/// [title]'s chip on the Events tab.
AppChip cardChip(WidgetTester tester, String title) => tester.widget<AppChip>(
  find.descendant(of: cardOf(title), matching: find.byType(AppChip)),
);

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(tabBarLabel(label));
  await tester.pumpAndSettle();
}

/// The day on the wheels (iPhone) or in Material's date picker (Android):
/// Saturday, December 19.
Future<void> pickDecember19(WidgetTester tester) async {
  await tapShown(tester, dateRow);
  if (onIphone) {
    await turnTo(tester, strings.wheelMonthLabel, 'December');
    await turnTo(tester, strings.wheelDayLabel, '19');
    await tester.tap(find.text(strings.monthPickerDone));
  } else {
    final material = MaterialLocalizations.of(
      tester.element(find.byType(DatePickerDialog)),
    );
    await tester.tap(find.byTooltip(material.nextMonthTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.text('19'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(material.okButtonLabel));
  }
  await tester.pumpAndSettle();
  expect(valueOf(tester, dateRow), 'Sat, Dec 19');
}

/// 8 PM on the time wheel (iPhone) or Material's time picker (Android).
Future<void> pick8pm(WidgetTester tester) async {
  if (onIphone) {
    await tapShown(tester, timeRow);
    await turnTo(tester, strings.wheelHourLabel, '8');
    await turnTo(tester, strings.wheelMinuteLabel, '00');
    await turnTo(tester, strings.wheelPeriodLabel, 'PM');
    await tester.tap(find.text(strings.monthPickerDone));
    await tester.pumpAndSettle();
  } else {
    await pickTimeOnAndroid(tester, hour: 8, minute: 0, pm: true);
  }
  expect(valueOf(tester, timeRow), '8:00 PM');
}

/// Sam, on Home with the new group's steps, taps Start and sends the swap:
/// Saturday, Dec 19 at 8 PM at Sam's Place, Secret Santa on, with the id
/// his phone picked, [swapId].
Future<void> samSendsTheSwap(WidgetTester tester, FriendPhones server) async {
  expect(onHome(strings.homeNewGetStarted), findsOneWidget);
  await tapShown(
    tester,
    find.widgetWithText(AppButton, strings.homeNewStart).first,
  );
  expect(createScreen, findsOneWidget);

  await type(tester, nameField, swap);
  await pickDecember19(tester);
  await pick8pm(tester);
  await fillWhere(tester, place: samsPlace);
  await tapShown(tester, santaSwitch);
  expect(tester.widget<AppSwitch>(santaSwitch).value, isTrue);
  expect(
    find.descendant(
      of: mainButton,
      matching: find.text(strings.eventFormSendTo('The Usuals')),
    ),
    findsWidgets,
  );
  await tapShown(tester, mainButton);

  expect(server.events.created.single.eventId, swapId);
  // Send opens the new event's page on Home (decision 6).
  expect(createScreen, findsNothing);
  expect(locationOf(tester), AppRoutes.eventOn(AppRoutes.home, swapId));
  expect(onEvent(find.text(swap)), findsOneWidget);
  expect(onEvent(find.text('Sat, Dec 19 · 8 PM')), findsOneWidget);
  expect(onEvent(find.text(samsPlace)), findsOneWidget);
  expect(onEvent(find.text(strings.eventYoureHosting)), findsOneWidget);
}

/// What the server holds for the swap: Sam's, in The Usuals, at 02:00 UTC,
/// with Secret Santa on.
void expectTheSwapStored(FriendPhones server) {
  final stored = server.events.eventWith(swapId);
  expect(stored, isNotNull);
  expect(stored!.title, swap);
  expect(stored.groupId, server.groupId);
  expect(stored.creatorId, sam.id);
  expect(stored.start, StartsAt(swapMoment));
  expect(stored.placeName, samsPlace);
  expect(stored.secretSanta, isTrue);
}

/// On a member's event page for the swap: the time on their phone, Sam as
/// host, and a More with no Edit event in it (event_screen_test.dart opens a
/// member's).
void expectMembersPage(String time) {
  expect(onEvent(find.text(swap)), findsOneWidget);
  expect(onEvent(find.text('Sat, Dec 19 · $time')), findsOneWidget);
  expect(onEvent(find.text(strings.eventHostedBy('Sam'))), findsOneWidget);
  expect(onEvent(find.text(strings.eventYoureHosting)), findsNothing);
  expect(moreButton, findsOneWidget);
  expect(find.text(strings.eventMenuEdit), findsNothing);
}

/// Jordan's phone opened from scratch: Up next shows his answer as its
/// chip, and the event page has it picked.
Future<void> restartAndExpectJordansAnswer(
  WidgetTester tester,
  FriendPhones server,
  FriendPhone jordans,
  RsvpResponse answer,
  String chip,
) async {
  await server.restart(tester, jordans);
  expect(onHome(swap), findsOneWidget);
  expect(upNextChip(tester).label, chip);
  await tester.tap(find.byType(UpNextCard));
  await tester.pumpAndSettle();
  expectMembersPage('9 PM');
  expect(rsvp(tester).picked, answer);
}

/// Jordan taps [label] on the event page: it is picked and saved at once,
/// before anything settles.
Future<void> jordanAnswers(
  WidgetTester tester,
  FriendPhones server,
  String label,
  RsvpResponse answer,
) async {
  await tester.tap(
    find.descendant(
      of: onEvent(find.byType(AppChoice<RsvpResponse>)),
      matching: find.text(label),
    ),
  );
  await tester.pump();
  expect(rsvp(tester).picked, answer);
  expect(server.events.answersTo(swapId)[jordan.id], answer);
  await tester.pumpAndSettle();
  expect(rsvp(tester).picked, answer);
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testWidgets(
    'Sam sends the swap with Secret Santa on from Home\'s Start; every '
    'other phone sees it after a pull down, 9 PM on Eastern and 8 PM on '
    'Central; Jordan\'s RSVP saves at once, survives restarts and changes; '
    'only Sam sees More, with Edit event',
    (tester) async {
      final (:server, :sams, :jordans, :centrals) = sevenPhones();

      // Every other phone has the app open before the swap exists: Jordan
      // on Home, with the new group's steps, the other five on Events.
      await server.restart(tester, jordans);
      expect(onHome(strings.homeNewGetStarted), findsOneWidget);
      expect(find.byType(UpNextCard), findsNothing);
      for (final phone in centrals) {
        await server.restart(tester, phone);
        await openTab(tester, strings.tabEvents);
        expect(onEvents(strings.eventsEmptyTitle), findsOneWidget);
      }

      // Line 1: Sam makes the swap from Home's Start.
      await server.restart(tester, sams);
      await samSendsTheSwap(tester, server);
      expectTheSwapStored(server);
      expect(server.events.created, hasLength(1));

      // Line 1 and 2: each phone on Central still shows no plans, until a
      // pull down brings the swap in, at 8 PM. Line 4: none has Edit.
      for (final phone in centrals) {
        final who = phone.person.firstName;
        await server.show(tester, phone);
        expect(onEvents(strings.eventsEmptyTitle), findsOneWidget, reason: who);
        await pullDown(tester, onEvents(strings.eventsEmptyTitle));
        expect(cardTitles(tester), [swap], reason: who);
        // Sam is Going on the swap he made, so it counts him.
        expect(
          onEvents('8 PM · $samsPlace · ${strings.eventGoingCount(1)}'),
          findsOneWidget,
          reason: who,
        );
        expect(cardChip(tester, swap).label, strings.eventChipReply);
        await tester.tap(cardOf(swap));
        await tester.pumpAndSettle();
        expectMembersPage('8 PM');
        expect(rsvp(tester).picked, isNull, reason: who);
      }

      // Jordan, on Eastern: Home still has the steps until a pull down;
      // then Up next is the swap at 9 PM, with Reply, and the steps leave.
      await server.show(tester, jordans);
      expect(onHome(strings.homeNewGetStarted), findsOneWidget);
      await pullDown(tester, onHome(strings.homeNewGetStarted));
      expect(onHome(strings.homeNewGetStarted), findsNothing);
      expect(onHome(swap), findsOneWidget);
      expect(onHome('9 PM · $samsPlace'), findsOneWidget);
      expect(onHome('8 PM · $samsPlace'), findsNothing);
      expect(upNextChip(tester).label, strings.eventChipReply);
      await openTab(tester, strings.tabEvents);
      expect(cardTitles(tester), [swap]);
      expect(
        onEvents('9 PM · $samsPlace · ${strings.eventGoingCount(1)}'),
        findsOneWidget,
      );

      // Line 3: nothing is picked until he answers; Going saves at once.
      await openTab(tester, strings.tabHome);
      await tester.tap(find.byType(UpNextCard));
      await tester.pumpAndSettle();
      expectMembersPage('9 PM');
      expect(rsvp(tester).picked, isNull);
      await jordanAnswers(
        tester,
        server,
        strings.eventRsvpGoing,
        RsvpResponse.going,
      );

      // A restart: the app opened from scratch shows Going.
      await restartAndExpectJordansAnswer(
        tester,
        server,
        jordans,
        RsvpResponse.going,
        strings.eventChipGoing,
      );

      // Changed to Can't go, which a restart keeps.
      await jordanAnswers(
        tester,
        server,
        strings.eventRsvpCantGo,
        RsvpResponse.no,
      );
      await restartAndExpectJordansAnswer(
        tester,
        server,
        jordans,
        RsvpResponse.no,
        strings.eventChipCantGo,
      );
      expect(server.events.answersTo(swapId), {
        sam.id: RsvpResponse.going,
        jordan.id: RsvpResponse.no,
      });
      expect(
        [for (final saved in server.events.answered) saved.response],
        [RsvpResponse.going, RsvpResponse.no],
      );

      // Line 4: Sam's page, still open from Send, has More; Edit event
      // opens his form filled in, on his own clock, Secret Santa on.
      await server.show(tester, sams);
      expect(moreButton, findsOneWidget);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.eventMenuEdit));
      await tester.pumpAndSettle();
      expect(editScreen, findsOneWidget);
      expect(textIn(tester, nameField), swap);
      expect(valueOf(tester, dateRow), 'Sat, Dec 19');
      expect(valueOf(tester, timeRow), '8:00 PM');
      expect(tester.widget<AppSwitch>(santaSwitch).value, isTrue);

      expect(server.events.created, hasLength(1));
      expect(server.events.updated, isEmpty);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );
}
