// Money piece 1 · The split: Home with the host's offer to split the cost,
// and Split the cost filled in, eight who came.
import 'package:flutter_test/flutter_test.dart';

import '../features/split/split_kit.dart';
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;

/// Sam's Home with the offer for last night's Taco night, eight who came.
Future<BoardWorld> _offer(WidgetTester tester) async {
  final world = BoardWorld();
  world.splits.put(offerOf(sam, groupId: world.groupId));
  await world.pump(tester);
  return world;
}

final money1SplitShots = [
  BoardShot(board: 'V2CostOffer', dark: 'DarkV2CostOffer', open: _offer),
  BoardShot(
    board: 'V2CostSplit',
    dark: 'DarkV2CostSplit',
    open: (tester) async {
      await _offer(tester);
      await tapShownSettled(tester, buttonOf(strings.splitOfferSplit));
      await typeSplitNote(tester, 'Turkey and groceries');
      await typeSplitTotal(tester, '120');
      await still(tester);
    },
  ),
];
