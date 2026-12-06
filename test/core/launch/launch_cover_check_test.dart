// Motion 25 · Starting up waits for the launch's checks (Sprint 15): on a
// signed-in start the spin holds while the version is checked, and landing
// on No connection or Update required counts as ready.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/app_version.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/launch/launch_schedule.dart';
import 'package:rounds/core/launch/opening_cover.dart';
import 'package:rounds/core/launch/spinning_mark.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/system/no_connection_screen.dart';
import 'package:rounds/features/system/update_required_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_launch_versions.dart';
import '../../support/router_path.dart';

/// A signed-in cold start with Motion 25 on, as `main.dart` makes it.
Future<void> coldStart(
  WidgetTester tester, {
  bool onlineAtStart = true,
  FakeInstalledVersion? installed,
  FakeMinimumVersions? minimum,
}) async {
  usePhone(tester, everydayPhone);
  await tester.pumpWidget(
    appOnFakes(
      auth: FakeAuth.signedInAs(testPeople.first),
      overrides: [
        startUpMotionProvider.overrideWithValue(true),
        ...launchOverrides(
          onlineAtStart: onlineAtStart,
          installed: installed,
          minimum: minimum,
        ),
      ],
    ),
  );
}

/// Pumps [length] a stagger at a time.
Future<void> pumpFor(WidgetTester tester, Duration length) async {
  const step = AppDurations.durationStagger;
  for (var at = Duration.zero; at < length; at += step) {
    await tester.pump(step);
  }
}

double joinNow(WidgetTester tester) =>
    tester.widget<SpinningMark>(find.byType(SpinningMark).first).join;

void main() {
  testWidgets('the spin holds while the version is checked, past Home '
      "having its read, then finishes once it's clear", (tester) async {
    final minimum = FakeMinimumVersions()..waiting = Completer();
    await coldStart(tester, minimum: minimum);
    await tester.pump();
    for (var i = 0; i < 80; i++) {
      await tester.pump(AppDurations.durationStagger);
      expect(joinNow(tester), 0, reason: 'checking: the circles stay apart');
    }
    expect(routerPath(tester), AppRoutes.home);

    minimum.waiting!.complete(const AppVersion(1, 0, 0));
    // The turn under way ends, then the finish joins them.
    await pumpFor(tester, StartUpSchedule.turn * 2);
    expect(joinNow(tester), greaterThan(0));
    await pumpFor(tester, StartUpSchedule.finish);
    await tester.pumpAndSettle();
    expect(find.byType(OpeningCover), findsNothing);
  });

  testWidgets('landing on Update required is ready', (tester) async {
    await coldStart(
      tester,
      installed: FakeInstalledVersion(const AppVersion(1, 0, 0)),
      minimum: FakeMinimumVersions(const AppVersion(2, 0, 0)),
    );
    await pumpFor(tester, StartUpSchedule.turn * 2 + StartUpSchedule.finish);
    await tester.pumpAndSettle();
    expect(find.byType(OpeningCover), findsNothing);
    expect(find.byType(UpdateRequiredScreen), findsOneWidget);
  });

  testWidgets('landing on No connection is ready', (tester) async {
    await coldStart(tester, onlineAtStart: false);
    await pumpFor(tester, StartUpSchedule.turn * 2 + StartUpSchedule.finish);
    await tester.pumpAndSettle();
    expect(find.byType(OpeningCover), findsNothing);
    expect(find.byType(NoConnectionScreen), findsOneWidget);
  });
}
