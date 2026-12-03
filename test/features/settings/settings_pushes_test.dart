// Settings' pushes-off banner (MvpSettingsOff): shown while the phone has
// pushes off for the app, askable or blocked. Turn on shows the phone's
// prompt when it can, and this phone registers once allowed; when blocked
// it opens the phone's Settings, and the banner reads the permission again
// when the app comes back.
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/pushes/push_permission.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_pushes.dart';
import 'settings_test_kit.dart';

void main() {
  final banner = find.text(strings.settingsPushesOffTitle(AppConfig.appName));
  final turnOn = find.widgetWithText(AppButton, strings.settingsPushesTurnOn);

  Future<void> open(
    WidgetTester tester,
    FakePushPermission permission, {
    FakeDeviceRepository? devices,
  }) async {
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      pushPermission: permission,
      devices: devices,
      pushMessages: FakePushMessages(),
    );
    await openSettings(tester);
  }

  Future<void> comeBack(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('no banner while pushes are allowed', (tester) async {
    await open(tester, FakePushPermission(state: PushPermissionState.allowed));
    expect(banner, findsNothing);
  });

  testWidgets('askable: the banner shows, and Turn on asks the phone', (
    tester,
  ) async {
    final permission = FakePushPermission();
    final devices = FakeDeviceRepository();
    await open(tester, permission, devices: devices);
    expect(banner, findsOneWidget);

    await tapAndSettle(tester, turnOn);
    expect(permission.requests, 1);
    expect(permission.settingsOpened, 0);
    expect(banner, findsNothing);
    expect(devices.calls.where((c) => c.action == 'register'), isNotEmpty);
  });

  testWidgets('askable and still no: the banner stays', (tester) async {
    final permission = FakePushPermission(
      afterRequest: PushPermissionState.blocked,
    );
    await open(tester, permission);
    await tapAndSettle(tester, turnOn);
    expect(permission.requests, 1);
    expect(banner, findsOneWidget);
  });

  testWidgets("blocked: Turn on opens the phone's Settings; coming back "
      'allowed hides the banner', (tester) async {
    final permission = FakePushPermission(state: PushPermissionState.blocked);
    await open(tester, permission);
    expect(banner, findsOneWidget);

    await tapAndSettle(tester, turnOn);
    expect(permission.requests, 0);
    expect(permission.settingsOpened, 1);
    expect(banner, findsOneWidget);

    permission.state = PushPermissionState.allowed;
    await comeBack(tester);
    expect(banner, findsNothing);
  });

  testWidgets('pushes turned off in the phone show the banner on return', (
    tester,
  ) async {
    final permission = FakePushPermission(state: PushPermissionState.allowed);
    await open(tester, permission);
    permission.state = PushPermissionState.blocked;
    await comeBack(tester);
    expect(banner, findsOneWidget);
  });
}
