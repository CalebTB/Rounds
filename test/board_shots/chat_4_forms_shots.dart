// Chat piece 4 · The forms from a message (Part C): Split the cost from
// Sam's "I paid $40 for ice and drinks" before Pizza + Mario Kart, New
// event from Jordan's "Leftovers lunch Sunday at 1?" and Find a date from
// Jordan's "Game night, Fri or Sat?", both in The Usuals' crew chat. Each
// opens straight from its starter, as the hold menu opens it. The boards'
// eight Going are the five Going to Pizza + Mario Kart here, and on the
// boards' Saturday the poll's Saturday is today.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show FocusManager;
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat_plan/plan_source.dart';
import 'package:rounds/features/chat_plan/plan_start.dart';
import 'package:rounds/features/chat_plan/start_event.dart';
import 'package:rounds/features/chat_plan/start_poll.dart';
import 'package:rounds/features/chat_plan/start_split.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../features/chat_plan/forms_kit.dart' show messageIn, startOn;
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;

/// Sam's Home, then [start] opened for [source] in [world]'s rooms.
Future<void> _open(
  WidgetTester tester,
  PlanStart start,
  PlanSource Function(BoardWorld world) source,
) async {
  final world = BoardWorld(money: false);
  world.money.putPayLinks(
    sam.id,
    const PayLinks(venmo: 'sam-r', cashApp: null, zelle: null),
  );
  await world.pump(tester);
  await startOn(tester, world, start, source(world));
  FocusManager.instance.primaryFocus?.unfocus();
  await still(tester);
}

final chat4FormsShots = [
  BoardShot(
    board: 'V2ExpenseFromChat',
    dark: 'DarkV2ExpenseFromChat',
    open: (tester) => _open(
      tester,
      const StartSplit(),
      (world) => messageIn(
        EventChatRoom(world.ids!.pizza),
        r'I paid $40 for ice and drinks',
      ),
    ),
  ),
  BoardShot(
    board: 'V2CreateFromChat',
    dark: 'DarkV2CreateFromChat',
    open: (tester) => _open(
      tester,
      const StartEvent(),
      (world) => messageIn(
        GroupChatRoom(world.groupId),
        'Leftovers lunch Sunday at 1?',
        author: jordan,
      ),
    ),
  ),
  BoardShot(
    board: 'V2PollFromChat',
    dark: 'DarkV2PollFromChat',
    open: (tester) => _open(
      tester,
      const StartPoll(),
      (world) => messageIn(
        GroupChatRoom(world.groupId),
        'Game night, Fri or Sat?',
        author: jordan,
      ),
    ),
  ),
];
