// The launch's order (Sprint 15): connection, then version, then sign-in.
// No connection and Update required take a signed-out and a signed-in
// start alike, and once the launch is clear the start goes on to Welcome
// or Home.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/launch_check_notifier.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/system/no_connection_screen.dart';
import 'package:rounds/features/system/update_required_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_launch_versions.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';

const old = AppVersion(1, 0, 0);
const current = AppVersion(1, 1, 0);

final starts = {
  'signed out': (FakeAuth.signedOut, WelcomeScreen, AppRoutes.welcome),
  'signed in': (
    () => FakeAuth.signedInAs(testPeople.first),
    HomeScreen,
    AppRoutes.home,
  ),
};

/// The launch check of the app showing [screen].
LaunchCheckNotifier launchOf(WidgetTester tester, Type screen) =>
    ProviderScope.containerOf(
      tester.element(find.byType(screen)),
    ).read(launchCheckProvider.notifier);

void main() {
  for (final MapEntry(key: who, value: (auth, after, path)) in starts.entries) {
    testWidgets('$who, offline with nothing saved: No connection, then '
        'Try again online goes on to ${after.toString()}', (tester) async {
      final online = FakeOnlineStatus(online: false);
      await pumpApp(
        tester,
        auth: auth(),
        online: online,
        overrides: launchOverrides(onlineAtStart: false),
      );
      expect(find.byType(NoConnectionScreen), findsOneWidget);
      expect(find.byType(after), findsNothing);
      expect(routerPath(tester), AppRoutes.noConnection);

      online.online = true;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(find.byType(NoConnectionScreen), findsNothing);
      expect(find.byType(after), findsOneWidget);
      expect(routerPath(tester), path);
    });

    testWidgets('$who, too old: Update required, then clear goes on to '
        '${after.toString()}', (tester) async {
      final minimum = FakeMinimumVersions(current);
      await pumpApp(
        tester,
        auth: auth(),
        overrides: launchOverrides(
          installed: FakeInstalledVersion(old),
          minimum: minimum,
        ),
      );
      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
      expect(find.byType(after), findsNothing);
      expect(routerPath(tester), AppRoutes.updateRequired);

      minimum.minimum = old;
      await launchOf(tester, UpdateRequiredScreen).retry();
      await tester.pumpAndSettle();
      expect(find.byType(UpdateRequiredScreen), findsNothing);
      expect(find.byType(after), findsOneWidget);
      expect(routerPath(tester), path);
    });

    testWidgets('$who, offline with plans saved: straight on to '
        '${after.toString()}', (tester) async {
      await pumpApp(
        tester,
        auth: auth(),
        online: FakeOnlineStatus(online: false),
        overrides: launchOverrides(onlineAtStart: false, savedPlans: true),
      );
      expect(find.byType(NoConnectionScreen), findsNothing);
      expect(find.byType(after), findsOneWidget);
    });

    testWidgets('$who, while the version is checked: lands as it would, '
        'then Update required when the answer is too old', (tester) async {
      final minimum = FakeMinimumVersions()..waiting = Completer();
      await pumpApp(
        tester,
        auth: auth(),
        overrides: launchOverrides(
          installed: FakeInstalledVersion(old),
          minimum: minimum,
        ),
      );
      expect(find.byType(after), findsOneWidget);

      minimum.waiting!.complete(current);
      await tester.pumpAndSettle();
      expect(find.byType(UpdateRequiredScreen), findsOneWidget);
      expect(find.byType(after), findsNothing);
    });
  }

  testWidgets('with the checks off, as in every test, nothing stops the '
      'start', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedOut());
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });
}
