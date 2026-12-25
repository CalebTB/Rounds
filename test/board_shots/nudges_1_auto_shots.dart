// Nudges piece 1 · Automatic nudges and turning them down: Group settings
// with Nudges turned down, in Roommates, Alex's (V2NudgeDown). The board
// draws the Settings tab it was drawn on; the app keeps four tabs, so the
// row sits under Mute this group on Group settings, as V2ManageMute does.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';

import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_08_crew_shots.dart' show goIn, tapIn;

final nudges1AutoShots = [
  BoardShot(
    board: 'V2NudgeDown',
    dark: 'DarkV2NudgeDown',
    open: (tester) async {
      final world = BoardWorld(moreGroups: true);
      world.groups.nudgesOff[sam.id] = {world.roommates!};
      await world.pump(tester, withGroups: true);
      await goIn(tester, AppRoutes.youGroupsOn(AppRoutes.home));
      await tapIn(tester, find.text('Roommates'));
    },
  ),
];
