// Sprint 16.5 · Circles: the Crew tab with its circles, a circle's page,
// New circle, and Who's it for on New event, open and with Climbers
// picked.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event_form/whos_it_for_field.dart';

import '../features/crew/crew_test_kit.dart' show openCrew;
import '../features/event_form/event_form_support.dart'
    show openCreate, tapShown;
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart';
import 'sprint_08_crew_shots.dart';

/// Sam's group with Climbers and Book club.
Future<BoardWorld> _circles(WidgetTester tester) async {
  final world = BoardWorld(withCircles: true);
  await world.pump(tester);
  return world;
}

/// New event for Bouldering, Sat, Dec 5 at 10 AM at The Wall, with Who's
/// it for's sheet open.
Future<void> _whosItFor(WidgetTester tester) async {
  await _circles(tester);
  await openCreate(tester);
  await fillNewEvent(
    tester,
    name: 'Bouldering',
    month: 'December',
    day: '5',
    hour: '10',
    morning: true,
    place: 'The Wall',
    address: '40 Dock Road, Springfield',
  );
  await tapShown(tester, find.byType(WhosItForField));
}

final sprint16CirclesShots = [
  BoardShot(
    board: 'V2CircleCrew',
    dark: 'DarkV2CircleCrew',
    open: (tester) async {
      await _circles(tester);
      await openCrew(tester);
    },
  ),
  BoardShot(
    board: 'V2Circle',
    dark: 'DarkV2Circle',
    open: (tester) async {
      final world = await _circles(tester);
      await goIn(tester, AppRoutes.crewCircle(world.climbers!));
    },
  ),
  BoardShot(
    board: 'V2CircleNew',
    dark: 'DarkV2CircleNew',
    open: (tester) async {
      await _circles(tester);
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).push(AppRoutes.newCircle);
      await tester.pumpAndSettle();
      for (final name in ['Alex', 'Casey', 'Riley']) {
        await tapIn(tester, find.widgetWithText(AppPersonTile, name));
      }
      await still(tester);
    },
  ),
  BoardShot(board: 'V2CircleWho', dark: 'DarkV2CircleWho', open: _whosItFor),
  BoardShot(
    board: 'V2CircleCreate',
    dark: 'DarkV2CircleCreate',
    open: (tester) async {
      await _whosItFor(tester);
      await tester.tap(find.text('Climbers').last);
      await tester.pumpAndSettle();
    },
  ),
];
