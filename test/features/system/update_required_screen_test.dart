// Update required (MvpSysUpdate, Sprint 15): this build is below the
// server's minimum. It holds on the smallest and the largest phone at
// every text size, opens the store, and can't be closed.
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/links/store_links.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/brand/circles_apart.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/system/update_required_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_launch_versions.dart';
import '../../support/fake_link_opener.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import '../sign_in/sign_in_test_world.dart' show buttonWidget;
import 'system_test_world.dart';

Future<FakeLinkOpener> openTooOld(
  WidgetTester tester, {
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final links = FakeLinkOpener();
  await pumpApp(
    tester,
    auth: FakeAuth.signedOut(),
    links: links,
    overrides: launchOverrides(
      installed: FakeInstalledVersion(const AppVersion(1, 0, 0)),
      minimum: FakeMinimumVersions(const AppVersion(1, 1, 0)),
    ),
    phone: phone,
    textScale: textScale,
  );
  return links;
}

String get update => strings.updateRequiredButton(AppConfig.appName);

void main() {
  setUpAll(loadRoboto);

  testWidgets('its words, the mark and a plum Update button', (tester) async {
    await openTooOld(tester);
    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.updateRequired);
    expect(find.byType(BrandLockup), findsOneWidget);
    expect(find.byType(CirclesApart), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ErrorState),
        matching: find.byType(CirclesMark),
      ),
      findsOneWidget,
    );
    expect(
      find.text(strings.updateRequiredTitle(AppConfig.appName)),
      findsOneWidget,
    );
    expect(find.text(strings.updateRequiredMessage), findsOneWidget);
    final button = buttonWidget(tester, update);
    expect(button.tone, AppButtonTone.primary);
    expect(button.size, AppButtonSize.medium);
    expect(button.icon, isNull);
  });

  testWidgets("Update opens the app's store page", (tester) async {
    final links = await openTooOld(tester);
    await tester.tap(find.text(update));
    await tester.pumpAndSettle();
    expect(links.opened, [storePage(defaultTargetPlatform)]);
    expect(
      links.opened.single.toString(),
      startsWith('https://play.google.com/store/apps/details'),
    );
  });

  testWidgets("a store that won't open says so, with Retry", (tester) async {
    final links = await openTooOld(tester);
    links.opens = false;
    await tester.tap(find.text(update));
    await tester.pumpAndSettle();
    expect(find.text(strings.updateRequiredOpenFailed), findsOneWidget);
  });

  testWidgets("it can't be closed: no back button, and back does nothing", (
    tester,
  ) async {
    await openTooOld(tester);
    expect(find.byType(TopBarBack), findsNothing);
    expect(find.byType(TopBarBackArrow), findsNothing);

    final asked = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      asked.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(asked, isNot(contains('SystemNavigator.pop')));
    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.updateRequired);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      testWidgets('it holds on the ${phone.name} at ${scale}x text', (
        tester,
      ) async {
        await openTooOld(tester, phone: phone, textScale: scale);
        await expectHolds(
          tester,
          UpdateRequiredScreen,
          lines: [
            strings.updateRequiredTitle(AppConfig.appName),
            strings.updateRequiredMessage,
          ],
          button: update,
        );
      });
    }
  }
}
