// Sprint 16 · More than one group, on the other tabs: each tab with the
// group selector in its top bar, in Sam's three groups.
import 'board_shot.dart';
import 'sprint_02_events_shots.dart';

final sprint16TabsShots = [
  BoardShot(
    board: 'V2TabEvents',
    dark: 'DarkV2TabEvents',
    open: (tester) => eventsTab(tester, moreGroups: true),
  ),
];
