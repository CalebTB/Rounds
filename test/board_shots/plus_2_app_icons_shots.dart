// Rounds+ piece 2 · App icons: Settings with its App icon row, and the
// picker with Rounds+, and after a pick. The iPhone's own
// message (V2AppIconChanged), the Home Screen (V2AppIconHome) and the
// icons' styles (V2AppIconStyles) are the phone's to draw.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/features/app_icon/app_icon_choice.dart';
import 'package:rounds/features/settings/settings_app_icon_row.dart';

import '../features/app_icon/app_icon_kit.dart';
import '../features/settings/settings_test_kit.dart' show openSettings;
import '../support/fake_group_limits_repository.dart';
import 'board_shot.dart';
import 'board_world.dart';

/// Sam's app on an iPhone that can swap its icon, wearing [icon], in The
/// Usuals with Rounds+, the phone's pushes allowed.
Future<void> _app(
  WidgetTester tester, {
  AppIconChoice icon = AppIconChoice.standard,
}) => (BoardWorld()..groupLimits.limits = fakePlusGroupLimits).pump(
  tester,
  pushes: PushPermissionState.allowed,
  overrides: appIconOn(
    FakePhoneAppIcon(name: icon.phoneName),
    FakeAppIconRepository(every: true),
  ),
);

/// The picker over Settings.
Future<void> _picker(
  WidgetTester tester, {
  AppIconChoice icon = AppIconChoice.standard,
}) async {
  await _app(tester, icon: icon);
  await openAppIcon(tester);
}

final plus2AppIconsShots = [
  BoardShot(
    board: 'V2SettingsAppIcon',
    dark: 'DarkV2SettingsAppIcon',
    open: (tester) async {
      // The new row in the middle of the screen, Appearance over it and
      // Calendar feed under it. The version line stays out of sight, so
      // the shot holds from one release to the next.
      await _app(tester);
      await openSettings(tester);
      await Scrollable.ensureVisible(
        tester.element(find.byType(SettingsAppIconRow)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2AppIconPick',
    dark: 'DarkV2AppIconPick',
    open: (tester) => _picker(tester),
  ),
  BoardShot(
    board: 'V2AppIconPicked',
    dark: 'DarkV2AppIconPicked',
    open: (tester) => _picker(tester, icon: AppIconChoice.coral),
  ),
];
