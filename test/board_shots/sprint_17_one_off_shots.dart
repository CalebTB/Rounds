// Sprint 17 · One-offs and guests: New event's Who's it for, inside a
// one-off as a guest and as its host, a group event with guests, a guest
// getting the app, and Make it a round. V2OneOffSettings has no shot: the
// app has no Settings tab in a one-off (Caleb, Dec 12).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/links/event_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';

import '../features/event_form/event_form_support.dart'
    show noteField, tapShown, type;
import '../features/one_offs/one_off_world.dart' show openTab, routerOf;
import '../support/app_harness.dart';
import '../support/fake_incoming_links.dart';
import 'board_shot.dart';
import 'one_off_board.dart';
import 'sprint_02_events_shots.dart';

/// Create event filled in for the group, with its note.
Future<void> _forGroup(WidgetTester tester) async {
  await friendsgivingForm(tester);
  await type(tester, noteField, 'Doors at 5, food around 6.');
  await tester.ensureVisible(find.byType(WhosItForField));
  await still(tester);
}

/// Create event for just a guest list: Sam's 30th, Dec 19 at 8 PM.
Future<void> _forGuestList(WidgetTester tester) async {
  await openNewEvent(tester);
  await tapShown(tester, find.byType(WhosItForField));
  await tapShown(tester, find.text(strings.whosItForGuestList));
  await fillNewEvent(
    tester,
    name: 'Sam’s 30th',
    month: 'December',
    day: '19',
    hour: '8',
    place: 'The Alibi',
    address: '88 Canal Street, Springfield',
  );
}

/// Inside one of the boards' one-offs, on [tab] when given.
Future<OneOffBoard> _inside(
  WidgetTester tester,
  String Function(OneOffBoard board) pick, {
  String? tab,
}) async {
  final board = OneOffBoard();
  await board.pump(tester, inside: pick(board));
  if (tab != null) await openTab(tester, tab);
  return board;
}

/// The Usuals' Friendsgiving with guests, on its page.
Future<void> _withGuests(WidgetTester tester) async {
  final board = OneOffBoard();
  final id = board.friendsgivingWithGuests();
  await board.pump(tester);
  routerOf(tester).go(AppRoutes.eventOn(AppRoutes.events, id));
  await tester.pumpAndSettle();
}

/// Make it a round's sheet over Game night, which is over.
Future<void> _roundSheet(WidgetTester tester) async {
  await _inside(tester, (board) => board.gameNight);
  await tapShown(tester, find.text(strings.pastEventMakeRound));
}

final sprint17Shots = [
  BoardShot(board: 'V2CreateWho', dark: 'DarkV2CreateWho', open: _forGroup),
  BoardShot(
    board: 'V2CreateWhoSheet',
    dark: 'DarkV2CreateWhoSheet',
    open: (tester) async {
      await _forGroup(tester);
      await tapShown(tester, find.byType(WhosItForField));
    },
  ),
  BoardShot(
    board: 'V2CreateOneOff',
    dark: 'DarkV2CreateOneOff',
    open: _forGuestList,
  ),
  BoardShot(
    board: 'V2OneOffInside',
    dark: 'DarkV2OneOffInside',
    open: (tester) => _inside(tester, (board) => board.housewarming),
  ),
  BoardShot(
    board: 'V2OneOffGuests',
    dark: 'DarkV2OneOffGuests',
    open: (tester) => _inside(
      tester,
      (board) => board.housewarming,
      tab: strings.oneOffTabGuests,
    ),
  ),
  BoardShot(
    board: 'V2OneOffMoney',
    dark: 'DarkV2OneOffMoney',
    open: (tester) =>
        _inside(tester, (board) => board.housewarming, tab: strings.tabMoney),
  ),
  BoardShot(
    board: 'V2OneOffHostGuests',
    dark: 'DarkV2OneOffHostGuests',
    open: (tester) => _inside(
      tester,
      (board) => board.birthday,
      tab: strings.oneOffTabGuests,
    ),
  ),
  BoardShot(
    board: 'V2GuestRemove',
    dark: 'DarkV2GuestRemove',
    open: (tester) async {
      await _inside(
        tester,
        (board) => board.birthday,
        tab: strings.oneOffTabGuests,
      );
      await tapShown(tester, find.text('Tess'));
    },
  ),
  BoardShot(
    board: 'V2GuestApp',
    dark: 'DarkV2GuestApp',
    open: (tester) async {
      final board = OneOffBoard();
      board.oneOffs.claimable['ABCD2345:web'] = board.housewarming;
      final links = FakeIncomingLinks();
      await board.pump(tester, incomingLinks: links);
      links.open(
        EventLinks.build(
          'ABCD2345',
        ).replace(queryParameters: {EventLinks.tokenQuery: 'web'}),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.guestJoinConfirm));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2EventGuests',
    dark: 'DarkV2EventGuests',
    open: _withGuests,
  ),
  BoardShot(
    board: 'V2GuestList',
    dark: 'DarkV2GuestList',
    open: (tester) async {
      await _withGuests(tester);
      await tapShown(tester, find.text(strings.eventSeeAll));
    },
  ),
  BoardShot(
    board: 'V2OneOffOver',
    dark: 'DarkV2OneOffOver',
    open: (tester) => _inside(tester, (board) => board.gameNight),
  ),
  BoardShot(board: 'V2RoundSheet', dark: 'DarkV2RoundSheet', open: _roundSheet),
  BoardShot(
    board: 'V2RoundGroup',
    dark: 'DarkV2RoundGroup',
    open: (tester) async {
      await _roundSheet(tester);
      await tapShown(tester, find.text(strings.roundSheetGroup(6)));
      await tester.enterText(find.byType(EditableText), 'Game night crew');
      await still(tester);
    },
  ),
];
