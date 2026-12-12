// Sprint 15 · Release: the two screens a start can stop on, No connection
// and Update required, opened as the system tests open them.
import 'package:rounds/core/launch/app_version.dart';

import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import '../support/fake_launch_versions.dart';
import '../support/fake_online_status.dart';
import 'board_shot.dart';

final sprint15Shots = [
  BoardShot(
    board: 'MvpSysOffline',
    dark: 'DarkSysOffline',
    open: (tester) => pumpApp(
      tester,
      auth: FakeAuth.signedOut(),
      online: FakeOnlineStatus(online: false),
      overrides: launchOverrides(onlineAtStart: false),
    ),
  ),
  BoardShot(
    board: 'MvpSysUpdate',
    dark: 'DarkSysUpdate',
    open: (tester) => pumpApp(
      tester,
      auth: FakeAuth.signedOut(),
      overrides: launchOverrides(
        installed: FakeInstalledVersion(const AppVersion(1, 0, 0)),
        minimum: FakeMinimumVersions(const AppVersion(1, 1, 0)),
      ),
    ),
  ),
];
