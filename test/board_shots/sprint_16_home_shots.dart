// Sprint 16 · More than one group, on Home and groups: Home with the
// group selector, its menu, Home's loading, offline and failed states in
// more than one group, Start or join another group, and Your groups.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/groups/selector/group_selector_pill.dart';

import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_home_shots.dart';

/// Sam's Home, in three groups, The Usuals picked.
Future<BoardWorld> _home(WidgetTester tester) async {
  final world = BoardWorld(moreGroups: true);
  await world.pump(tester, withGroups: true);
  return world;
}

/// Pushes [path] over the tabs, as its button does, and lets it settle.
Future<void> _push(WidgetTester tester, String path) async {
  unawaited(GoRouter.of(tester.element(find.byType(AppTabBar))).push(path));
  await tester.pumpAndSettle();
}

/// Goes to [path] in the tabs, and lets it settle.
Future<void> _go(WidgetTester tester, String path) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(path);
  await tester.pumpAndSettle();
}

final sprint16HomeShots = [
  BoardShot(board: 'V2SelectorHome', dark: 'DarkV2SelectorHome', open: _home),
  BoardShot(
    board: 'V2SelectorOpen',
    dark: 'DarkV2SelectorOpen',
    open: (tester) async {
      await _home(tester);
      await tester.tap(find.byType(GroupSelectorPill).hitTestable());
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2HomeLoading',
    dark: 'DarkV2HomeLoading',
    open: (tester) => homeLoading(tester, withGroups: true),
  ),
  BoardShot(
    board: 'V2HomeOffline',
    dark: 'DarkV2HomeOffline',
    open: (tester) => homeOffline(tester, withGroups: true),
  ),
  BoardShot(
    board: 'V2HomeError',
    dark: 'DarkV2HomeError',
    open: (tester) => homeError(tester, withGroups: true),
  ),
  BoardShot(
    board: 'V2GroupAdd',
    dark: 'DarkV2GroupAdd',
    open: (tester) async {
      await _home(tester);
      await _push(tester, AppRoutes.groupAdd);
    },
  ),
  BoardShot(
    board: 'V2YouGroups',
    dark: 'DarkV2YouGroups',
    open: (tester) async {
      final world = BoardWorld(moreGroups: true);
      world.groups.muted[world.auth.current!.id] = {world.roommates!};
      await world.pump(tester, withGroups: true);
      await _go(tester, AppRoutes.youGroupsOn(AppRoutes.home));
    },
  ),
];
