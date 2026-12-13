// Sprint 2 · Events: the Events tab, the event page and its host's menu,
// and Create and Edit event, on the boards' sample world and Friendsgiving.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../features/event/event_test_kit.dart' show moreButton;
import '../features/event_form/event_form_support.dart'
    show
        addressField,
        nameField,
        placeField,
        openCreate,
        openEdit,
        tapShown,
        type,
        dateRow;
import '../support/app_harness.dart';
import '../support/wheels.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'event_board.dart';

/// Puts the keyboard away and lets the screen settle, so no cursor blinks
/// in the picture.
Future<void> still(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Taps the Events tab and lets it settle.
Future<void> openEventsTab(WidgetTester tester) async {
  await tester.tap(tabBarLabel(strings.tabEvents));
  await tester.pumpAndSettle();
}

/// The Events tab with the boards' events, Trivia night cancelled and Game
/// night's poll, in more than one group when [moreGroups].
Future<void> eventsTab(WidgetTester tester, {bool moreGroups = false}) async {
  final world = BoardWorld(moreGroups: moreGroups)..addTabExtras();
  await world.pump(tester, withGroups: moreGroups);
  await openEventsTab(tester);
}

/// Create event over Home, on the boards' Saturday at noon in Central.
Future<BoardWorld> openNewEvent(WidgetTester tester) async {
  final world = BoardWorld(events: false, money: false);
  await world.pump(tester);
  await openCreate(tester);
  return world;
}

/// Create event filled in: [name]; the day wheel turned to [month] and
/// [day] and the time wheel to [hour], PM unless [morning]; Where's [place] and [address].
Future<void> fillNewEvent(
  WidgetTester tester, {
  required String name,
  String? month,
  String? day,
  required String hour,
  bool morning = false,
  required String place,
  String? address,
}) async {
  await type(tester, nameField, name);
  await tapShown(tester, dateRow);
  if (month != null) await turnTo(tester, strings.wheelMonthLabel, month);
  // The row fills only as the wheel turns: a turn on and back for today.
  await turn(tester, strings.wheelDayLabel, 1);
  await turnTo(tester, strings.wheelDayLabel, day ?? '28');
  await tester.tap(find.bySemanticsLabel(strings.wheelNextField));
  await tester.pumpAndSettle();
  await turnTo(tester, strings.wheelHourLabel, hour);
  if (morning) await turnTo(tester, strings.wheelPeriodLabel, 'AM');
  await tester.tap(find.text(strings.monthPickerDone));
  await tester.pumpAndSettle();
  // Where, by its label: with circles, Who's it for is a summary field too.
  await tapShown(
    tester,
    find.widgetWithText(AppSummaryField, strings.eventFormWhereLabel).first,
  );
  await type(tester, placeField, place);
  if (address != null) await type(tester, addressField, address);
  await tester.tap(find.text(strings.eventFormWhereDone));
  await tester.pumpAndSettle();
  await still(tester);
}

/// Create event filled in as MvpCreate draws it.
Future<void> friendsgivingForm(WidgetTester tester) async {
  await openNewEvent(tester);
  await fillNewEvent(
    tester,
    name: 'Friendsgiving',
    hour: '5',
    place: 'Jordan’s place',
    address: '214 Maple Street, Springfield',
  );
}

final sprint02EventsShots = [
  BoardShot(board: 'MvpEvents', dark: 'DarkEvents', open: eventsTab),
  BoardShot(
    board: 'MvpEventsEmpty',
    dark: 'DarkEventsEmpty',
    open: (tester) async {
      await BoardWorld(events: false).pump(tester);
      await openEventsTab(tester);
    },
  ),
  BoardShot(
    board: 'MvpEvent',
    dark: 'DarkEvent',
    open: (tester) => FriendsgivingBoard().open(tester),
  ),
  BoardShot(
    board: 'MvpEventMenu',
    dark: 'DarkEventMenu',
    open: (tester) async {
      await FriendsgivingBoard(me: jordan).open(tester);
      await tester.tap(moreButton);
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(board: 'MvpCreate', dark: 'DarkCreate', open: friendsgivingForm),
  BoardShot(
    board: 'MvpCreateEmpty',
    dark: 'DarkCreateEmpty',
    open: (tester) async {
      await openNewEvent(tester);
      await still(tester);
    },
  ),
  BoardShot(
    board: 'MvpCreateWhere',
    dark: 'DarkCreateWhere',
    open: (tester) async {
      await friendsgivingForm(tester);
      await tapShown(tester, find.text('Jordan’s place'));
      await still(tester);
    },
  ),
  BoardShot(
    board: 'MvpEdit',
    dark: 'DarkEdit',
    open: (tester) async {
      final board = FriendsgivingBoard(me: jordan);
      await board.pump(tester);
      await openEdit(tester, board.id, tab: AppRoutes.events);
      await still(tester);
    },
  ),
];
