// Money piece 1 · Money in the event: New event with its cost per person,
// the event page with the host's estimate before any cost, and the pay
// sheet from the Costs card. The host's Costs row (drawn on V2NudgeEvent,
// which is Nudges' board) is covered by event_cost_lines_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_costs_card.dart';
import 'package:rounds/features/event_form/cost_amount_field.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';

import '../features/event/event_test_kit.dart' show noonInCentral, onEvent;
import '../features/event_form/event_form_support.dart'
    show bringSwitch, noteField, openCreate, tapShown, type;
import '../features/member/member_money_kit.dart' show jordanLinks;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'event_board.dart';
import 'sprint_02_events_shots.dart';

/// New event as V2CostCreate draws it: for The Usuals, Friendsgiving on
/// Sat, Nov 28 at 5 PM, about $15 each, at Jordan's place with the note,
/// and the bring list on.
Future<void> _costCreate(WidgetTester tester) async {
  await BoardWorld(events: false, money: false, withCircles: true).pump(
    tester,
  );
  await openCreate(tester);
  await fillNewEvent(
    tester,
    name: 'Friendsgiving',
    hour: '5',
    place: 'Jordan’s place',
    address: '214 Maple Street, Springfield',
  );
  await type(tester, noteField, 'Doors at 5, food around 6.');
  await tapShown(tester, bringSwitch);
  await tapShown(
    tester,
    find.widgetWithText(AppListRow, strings.eventFormCostLabel),
  );
  await tester.enterText(
    find.descendant(
      of: find.byType(CostAmountField),
      matching: find.byType(EditableText),
    ),
    '15',
  );
  await tester.pump();
  await tapShown(
    tester,
    find.widgetWithText(AppButton, strings.eventCostSheetDone).first,
  );
  await still(tester);
  await tester.ensureVisible(find.byType(WhosItForField));
  await tester.pumpAndSettle();
}

/// Friendsgiving with Jordan's estimate and no cost yet (V2CostEvent).
Future<void> _costEvent(WidgetTester tester) =>
    FriendsgivingBoard(costPerHeadCents: 1500, groceries: false).open(tester);

/// Friendsgiving with Jordan's turkey and groceries, $15 each, and the pay
/// sheet open from the Costs card (V2CostPay).
Future<void> _costPay(WidgetTester tester) async {
  final board = FriendsgivingBoard(groceries: false);
  board.world.money
    ..putPayLinks(jordan.id, jordanLinks)
    ..split(
      id: 'turkey',
      eventId: board.id,
      eventTitle: 'Friendsgiving',
      payerId: jordan.id,
      amountCents: 10500,
      note: 'Turkey and groceries',
      people: [for (final person in testPeople) person.id],
      createdAt: noonInCentral.subtract(const Duration(hours: 2)).toUtc(),
    );
  await board.open(tester);
  final card = onEvent(find.byType(EventCostsCard));
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
}

final money1CostShots = [
  BoardShot(
    board: 'V2CostCreate',
    dark: 'DarkV2CostCreate',
    open: _costCreate,
  ),
  BoardShot(board: 'V2CostEvent', dark: 'DarkV2CostEvent', open: _costEvent),
  BoardShot(board: 'V2CostPay', dark: 'DarkV2CostPay', open: _costPay),
];

