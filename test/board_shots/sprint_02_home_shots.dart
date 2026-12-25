// Sprint 2 · Home: its four Home boards, on the boards' sample world.
// Offline is Sprint 15's saved plans, drawn on this board.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/money/money_failure.dart';

import 'board_shot.dart';
import 'board_world.dart';

/// Home with Sam's plans saved at 4:12 PM, then opened again offline.
Future<void> homeOffline(WidgetTester tester, {bool withGroups = false}) async {
  final world = BoardWorld(moreGroups: withGroups);
  // The banner shows the saved moment's own hour, so a phone's local
  // 4:12 PM, as the boards say, on Linux and on the Mac alike.
  world.clock.current = DateTime(2026, 11, 28, 16, 12);
  await world.pump(tester, withGroups: withGroups);
  world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
  world.events.hasAnyError = const EventsFailure(EventsProblem.unreachable);
  world.money.failure = MoneyFailureKind.offline;
  world.online.online = false;
  await world.pump(tester, withGroups: withGroups);
}

/// Home while the group is still loading, past the quiet wait, so its
/// skeleton shows.
Future<void> homeLoading(WidgetTester tester, {bool withGroups = false}) async {
  final world = BoardWorld(moreGroups: withGroups);
  world.crew.groupHold = Completer<void>();
  await world.pump(tester, settle: false, withGroups: withGroups);
  await tester.pump();
  await tester.pump(LoadingTiming.quietFor);
}

/// Home when its plans couldn't load.
Future<void> homeError(WidgetTester tester, {bool withGroups = false}) async {
  final world = BoardWorld(moreGroups: withGroups);
  world.events.hasAnyError = const EventsFailure(EventsProblem.unreachable);
  await world.pump(tester, withGroups: withGroups);
}

final sprint02HomeShots = [
  BoardShot(
    board: 'MvpHome',
    dark: 'DarkHome',
    open: (tester) => BoardWorld().pump(tester),
  ),
  BoardShot(
    board: 'MvpHomeOffline',
    dark: 'DarkHomeOffline',
    open: homeOffline,
  ),
  BoardShot(
    board: 'MvpHomeLoading',
    dark: 'DarkHomeLoading',
    open: homeLoading,
  ),
  BoardShot(board: 'MvpHomeError', dark: 'DarkHomeError', open: homeError),
];
