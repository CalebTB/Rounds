// Sprint 16 · More than one group, on the other tabs: each tab with the
// group selector in its top bar, in Sam's three groups.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';

import '../features/crew/crew_test_kit.dart' show openCrew;
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart';
import 'sprint_08_crew_shots.dart';
import 'sprint_10_money_shots.dart';

/// Sam's Home in three groups.
Future<BoardWorld> _inThree(WidgetTester tester) async {
  final world = BoardWorld(moreGroups: true);
  await world.pump(tester, withGroups: true);
  return world;
}

final sprint16TabsShots = [
  BoardShot(
    board: 'V2TabEvents',
    dark: 'DarkV2TabEvents',
    open: (tester) => eventsTab(tester, moreGroups: true),
  ),
  BoardShot(
    board: 'V2TabCrew',
    dark: 'DarkV2TabCrew',
    open: (tester) async {
      await _inThree(tester);
      await openCrew(tester);
    },
  ),
  BoardShot(
    board: 'V2TabMoney',
    dark: 'DarkV2TabMoney',
    open: (tester) async {
      await _inThree(tester);
      await openMoneyTab(tester);
    },
  ),
  BoardShot(
    board: 'V2ManageMute',
    dark: 'DarkV2ManageMute',
    open: (tester) async {
      await _inThree(tester);
      await goIn(tester, AppRoutes.youGroupsOn(AppRoutes.home));
      await tapIn(tester, find.text('Roommates'));
    },
  ),
];
