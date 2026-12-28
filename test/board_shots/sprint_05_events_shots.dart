// Sprint 5 · Events in full: the Past view and a past event's page, a
// cancelled event, the guest list, Repeats on Create event, and Edit
// event's cancel question.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/repeat_tile.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_view.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/money/expense.dart';

import '../features/event/event_test_kit.dart' as event;
import '../features/event_form/event_form_support.dart' show openEdit, tapShown;
import '../features/events/events_support.dart';
import '../support/app_harness.dart';
import '../support/fake_money_repository.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'event_board.dart';
import 'sprint_02_events_shots.dart';

/// [cost] put back with every share paid.
void _settle(FakeMoneyRepository money, Expense cost) => money.put(
  Expense(
    id: cost.id,
    eventId: cost.eventId,
    eventTitle: cost.eventTitle,
    payerId: cost.payerId,
    amountCents: cost.amountCents,
    note: cost.note,
    createdAt: cost.createdAt,
    shares: [
      for (final share in cost.shares)
        ExpenseShare(
          personId: share.personId,
          amountCents: share.amountCents,
          paidAt: share.paidAt ?? cost.createdAt,
          markedBy: share.markedBy ?? share.personId,
        ),
    ],
  ),
);

/// A day in 2026.
CalendarDay _on(int month, int day) => CalendarDay(2026, month, day);

/// Sam's past events as MvpEventsPast has them: Bonfire night and Lake
/// day in October, all settled; Cabin weekend, where Sam owes Jordan $18,
/// and the Labor Day cookout, settled, in September.
({BoardWorld world, String bonfire, String lake}) pastEventsWorld() {
  final world = BoardWorld(events: false, money: false);
  final all = {for (final p in testPeople) p: RsvpResponse.going};
  final six = {for (final p in testPeople.take(6)) p: RsvpResponse.going};
  final bonfire = world.add(
    'Bonfire night',
    central(_on(10, 17), 19),
    place: 'Sam’s backyard',
    answers: {for (final p in testPeople.take(5)) p: RsvpResponse.going},
  );
  world.events.putAnswer(bonfire, casey.id, RsvpResponse.going, guests: 3);
  final lake = world.add('Lake day', central(_on(10, 3), 11), answers: six);
  final cabin = world.add(
    'Cabin weekend',
    central(_on(9, 19), 16),
    host: jordan,
    answers: six,
  );
  final cookout = world.add(
    'Labor Day cookout',
    central(_on(9, 7), 13),
    answers: all,
  );
  world.events.putAnswer(cookout, riley.id, RsvpResponse.going, guests: 3);
  world.add('Pizza + Mario Kart', central(december(3), 19), place: 'Sam’s');
  Expense cost(String id, String eventId, String title, int cents, payer) =>
      world.money.split(
        id: id,
        eventId: eventId,
        eventTitle: title,
        payerId: payer.id,
        amountCents: cents,
        note: title,
        people: [for (final p in testPeople.take(6)) p.id],
        createdAt: world.clock.now().subtract(const Duration(days: 30)),
      );
  _settle(world.money, cost('smores', bonfire, 'Bonfire night', 4800, sam));
  _settle(world.money, cost('lake', lake, 'Lake day', 3600, alex));
  cost('cabin', cabin, 'Cabin weekend', 10800, jordan);
  _settle(
    world.money,
    cost('cookout', cookout, 'Labor Day cookout', 7200, sam),
  );
  return (world: world, bonfire: bonfire, lake: lake);
}

/// The Events tab on Past.
Future<void> openPastEvents(WidgetTester tester) async {
  await openEventsTab(tester);
  await tester.tap(
    find.descendant(
      of: find.byType(AppViewSwitch<EventsView>),
      matching: find.text(strings.eventsViewPast),
    ),
  );
  await tester.pumpAndSettle();
}

/// Bonfire night, over, as Alex sees it: Sam's, at Sam's backyard; Alex,
/// Sam, Jordan, Riley and Casey went, Casey with 3 guests, so 8 went; Sam's
/// $56 of s'mores and firewood, all paid back.
Future<void> _pastEvent(WidgetTester tester) async {
  final world = event.EventWorld(alex);
  final id = world.friendsgiving(
    host: sam,
    title: 'Bonfire night',
    start: StartsAt(event.zone.momentAt(_on(10, 17), const ClockTime(19, 0))),
    placeName: 'Sam’s backyard',
    address: '9 Elm Road',
    note: 'Bring a blanket.',
  );
  world.answers(id, {
    sam: RsvpResponse.going,
    jordan: RsvpResponse.going,
    alex: RsvpResponse.going,
    riley: RsvpResponse.going,
    morgan: RsvpResponse.maybe,
  });
  world.events.putAnswer(id, casey.id, RsvpResponse.going, guests: 3);
  _settle(
    world.money,
    world.money.split(
      id: 'smores',
      eventId: id,
      eventTitle: 'Bonfire night',
      payerId: sam.id,
      amountCents: 5600,
      note: 'S’mores + firewood',
      people: [for (final p in testPeople) p.id],
      createdAt: event.noonInCentral.subtract(const Duration(days: 40)).toUtc(),
    ),
  );
  await world.pump(tester);
  await event.openEvent(tester, id);
}

Finder get _repeatsRow =>
    find.widgetWithText(AppListRow, strings.eventFormRepeatsLabel);

/// Create event filled in for Pizza + Mario Kart, Thursday, Dec 3 at 7 PM
/// at Sam's, with Repeats open and [pick] tapped.
Future<void> _repeats(WidgetTester tester, String pick) async {
  await openNewEvent(tester);
  await fillNewEvent(
    tester,
    name: 'Pizza + Mario Kart',
    month: 'December',
    day: '3',
    hour: '7',
    place: 'Sam’s',
  );
  await tapShown(tester, _repeatsRow);
  await tester.tap(find.widgetWithText(RepeatTile, pick));
  await tester.pumpAndSettle();
  // A pick other than Custom closes the sheet; open it again on the pick.
  if (find.byType(RepeatTile).evaluate().isEmpty) {
    await tapShown(tester, _repeatsRow);
  }
  await still(tester);
}

final sprint05EventsShots = [
  BoardShot(
    board: 'MvpEventsPast',
    dark: 'DarkEventsPast',
    open: (tester) async {
      await pastEventsWorld().world.pump(tester);
      await openPastEvents(tester);
    },
  ),
  BoardShot(board: 'MvpEventPast', dark: 'DarkEventPast', open: _pastEvent),
  BoardShot(
    board: 'MvpEventCancelled',
    dark: 'DarkEventCancelled',
    open: (tester) => FriendsgivingBoard(cancelled: true).open(tester),
  ),
  BoardShot(
    board: 'MvpGuests',
    dark: 'DarkGuests',
    open: (tester) async {
      final board = FriendsgivingBoard(me: jordan);
      await board.pump(tester);
      event.openGuestsOn(tester, board.id);
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'MvpCreateRepeats',
    dark: 'DarkCreateRepeats',
    open: (tester) => _repeats(tester, 'Every week'),
  ),
  BoardShot(
    board: 'MvpCreateRepeatsCustom',
    dark: 'DarkCreateRepeatsCustom',
    open: (tester) => _repeats(tester, 'Custom'),
  ),
  BoardShot(
    board: 'MvpEditCancel',
    dark: 'DarkEditCancel',
    open: (tester) async {
      final board = FriendsgivingBoard(me: jordan);
      await board.pump(tester);
      await openEdit(tester, board.id, tab: AppRoutes.events);
      await tapShown(
        tester,
        find.widgetWithText(AppListRow, strings.eventCancel),
      );
      await still(tester);
    },
  ),
];
