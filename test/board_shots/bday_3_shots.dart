// Birthday piece 3 · The gift chip-in (the join): Jordan's chip-in for
// Casey's Stand mixer, from her birthday plan in The Usuals, as Sam, a
// friend who hasn't chipped in, sees it two weeks out. As in bday-1's
// shots, the boards' Priya is Casey and the boards' "You" is Sam; the
// boards' Sam, Marcus, Dana and Tess are Alex, Morgan, Riley and Taylor
// (bday-1's shots put the chip-in on the plan).
import 'package:flutter/widgets.dart' show EditableText, FocusManager;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/birthday/chip_in/chip_in_row.dart';

import '../support/app_harness.dart';
import 'bday_1_shots.dart' show caseysPlanTwoWeeksOut, tapShown;
import 'board_shot.dart';
import 'board_world.dart';

/// Casey's plan, then its Gift chip-in row, in [world].
Future<void> _fromPlanRow(WidgetTester tester, BoardWorld world) async {
  await world.pump(tester);
  await tapShown(tester, strings.birthdayOpenPlan);
  final row = find.byType(ChipInRow);
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Jordan's chip-in, $140 of $220 from five (V2BdayChipIn).
Future<void> _chipIn(WidgetTester tester) =>
    _fromPlanRow(tester, caseysPlanTwoWeeksOut());

/// Chip in's sheet over it, $30 typed in (V2BdayChipInPay).
Future<void> _chipInPay(WidgetTester tester) async {
  await _chipIn(tester);
  await tapShown(tester, strings.chipInButton);
  await tester.enterText(find.byType(EditableText).last, '30');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Start a chip-in, from the row of a plan with none yet, filled in as the
/// board has it (V2BdayChipInNew).
Future<void> _start(WidgetTester tester) async {
  final world = caseysPlanTwoWeeksOut();
  world.chipIns.chipIns.clear();
  world.wishlists.chipInLinks.clear();
  await _fromPlanRow(tester, world);
  final fields = find.byType(EditableText);
  await tester.enterText(fields.at(0), 'Stand mixer');
  await tester.enterText(fields.at(1), 'example.com/stand-mixer');
  await tester.enterText(fields.at(2), '220');
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

final bday3Shots = [
  BoardShot(
    board: 'V2BdayChipInNew',
    dark: 'DarkV2BdayChipInNew',
    open: _start,
  ),
  BoardShot(board: 'V2BdayChipIn', dark: 'DarkV2BdayChipIn', open: _chipIn),
  BoardShot(
    board: 'V2BdayChipInPay',
    dark: 'DarkV2BdayChipInPay',
    open: _chipInPay,
  ),
];
