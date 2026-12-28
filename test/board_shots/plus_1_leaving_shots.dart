// Rounds+ piece 1 · Part D, leaving while you pay: the three sheets that
// ask first, for the one who pays for The Usuals' Rounds+, which renews on
// Jan 9.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/manage/manage_leave_row.dart';

import '../features/plus/leaving/leaving_kit.dart';
import '../features/settings/settings_test_kit.dart'
    show actionRow, openSettings, tapAndSettle;
import '../support/app_harness.dart';
import '../support/fake_group_limits_repository.dart';
import '../support/fake_pass_repository.dart';
import '../support/fake_plus_store.dart';
import '../support/fake_pushes.dart';
import '../support/fake_time_zone.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_08_crew_shots.dart' show goIn, tapIn;

/// [me]'s app on an iPhone, [me] paying for The Usuals.
Future<void> _paying(WidgetTester tester, TestPerson me) {
  final world = BoardWorld(me: me);
  return pumpApp(
    tester,
    auth: world.auth,
    crew: world.crew,
    events: world.events,
    money: world.money,
    clock: world.clock,
    timeZone: FakeTimeZone.central,
    pushPermission: FakePushPermission(state: PushPermissionState.allowed),
    groupLimits: FakeGroupLimitsRepository(limits: fakePlusGroupLimits),
    passes: FakePassRepository()
      ..byGroup[world.groupId] = paidPass()
      ..paid = [(groupId: world.groupId, name: 'The Usuals')],
    plusStore: FakePlusStore(),
  );
}

/// The sheet over Group settings that [row] opens.
Future<void> _manage(WidgetTester tester, TestPerson me, String row) async {
  await _paying(tester, me);
  await goIn(tester, AppRoutes.crewManage);
  await tapIn(tester, find.widgetWithText(ManageLeaveRow, row));
}

final plus1LeavingShots = [
  BoardShot(
    board: 'V2PlusLeave',
    dark: 'DarkV2PlusLeave',
    open: (tester) => _manage(tester, alex, strings.manageLeave),
  ),
  BoardShot(
    board: 'V2PlusDelete',
    dark: 'DarkV2PlusDelete',
    open: (tester) => _manage(tester, sam, strings.manageDelete),
  ),
  BoardShot(
    board: 'V2PlusDeleteAccount',
    dark: 'DarkV2PlusDeleteAccount',
    open: (tester) async {
      await _paying(tester, jordan);
      await openSettings(tester);
      await tapAndSettle(tester, actionRow(strings.settingsDeleteAccount));
    },
  ),
];
