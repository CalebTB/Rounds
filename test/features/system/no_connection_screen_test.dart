// No connection (MvpSysOffline, Sprint 15): a start offline with no plans
// saved on the phone. It holds on the smallest and the largest phone at
// every text size, and Try again asks again.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/brand/circles_apart.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/system/no_connection_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_launch_versions.dart';
import '../../support/fake_online_status.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../sign_in/sign_in_test_world.dart' show buttonWidget;
import 'system_test_world.dart';

Future<FakeOnlineStatus> openOffline(
  WidgetTester tester, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final online = FakeOnlineStatus(online: false);
  await pumpApp(
    tester,
    auth: FakeAuth.signedOut(),
    online: online,
    overrides: launchOverrides(onlineAtStart: false),
    phone: phone,
    textScale: textScale,
  );
  return online;
}

void main() {
  setUpAll(loadRoboto);

  testWidgets("its words, the error picture and a fill Try again with the "
      'refresh icon', (tester) async {
    await openOffline(tester);
    expect(find.byType(NoConnectionScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.noConnection);
    expect(find.byType(BrandLockup), findsOneWidget);
    expect(find.byType(CirclesApart), findsOneWidget);
    expect(find.text(strings.noConnectionTitle), findsOneWidget);
    expect(
      find.text(strings.noConnectionMessage(AppConfig.appName)),
      findsOneWidget,
    );
    final retry = buttonWidget(tester, strings.errorStateTryAgain);
    expect(retry.tone, AppButtonTone.secondary);
    expect(retry.size, AppButtonSize.medium);
    expect(retry.icon, AppIcons.retry);
  });

  testWidgets('Try again, online now, goes on to sign-in', (tester) async {
    final online = await openOffline(tester);
    online.online = true;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(find.byType(NoConnectionScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('Try again, still offline, stays', (tester) async {
    await openOffline(tester);
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expect(find.byType(NoConnectionScreen), findsOneWidget);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('it holds on the ${phone.name} at ${scale}x text', (
        tester,
      ) async {
        await openOffline(tester, phone: phone, textScale: scale);
        await expectHolds(
          tester,
          NoConnectionScreen,
          lines: [
            strings.noConnectionTitle,
            strings.noConnectionMessage(AppConfig.appName),
          ],
          button: strings.errorStateTryAgain,
        );
      });
    }
  }
}
