import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/launch/intro_mark.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/launch/launch_schedule.dart';
import 'package:rounds/core/launch/return_cover.dart';
import 'package:rounds/core/launch/rising_letters.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/launch_amounts.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/brand/brand_lockup.dart';
import 'package:rounds/core/widgets/brand/circles_mark.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/router_path.dart';

/// Starts the app cold, as `main.dart` does: [firstOpen] is what the phone
/// said before the first frame.
Future<void> coldStart(
  WidgetTester tester, {
  required FakeAuth auth,
  bool firstOpen = false,
}) async {
  usePhone(tester, everydayPhone);
  // The app on fakes, with the first open added to its own overrides: a
  // scope nested around it would not reach the providers it overrides.
  final fakes = appOnFakes(auth: auth) as ProviderScope;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fakes.overrides,
        firstOpenProvider.overrideWithValue(firstOpen),
      ],
      child: fakes.child,
    ),
  );
}

/// The app goes to the background and comes back, as the phone moves it.
void goAwayAndBack(WidgetTester tester) {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// No text on screen sits under anything that scales it: text only moves
/// and fades in a motion.
void expectNoTextScales(WidgetTester tester) {
  for (final text in tester.elementList(find.byType(Text))) {
    text.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      expect(widget, isNot(isA<ScaleTransition>()));
      expect(widget, isNot(isA<SizeTransition>()));
      if (widget is Transform) {
        expect(
          widget.transform.getMaxScaleOnAxis(),
          moreOrLessEquals(1),
          reason: 'a Transform scales "${(text.widget as Text).data}"',
        );
      }
      return true;
    });
  }
}

void main() {
  group('Motion 1 · Launch → Welcome', () {
    testWidgets('plays on a first open with nobody signed in: the first '
        'frame is plain plum, then the mark gathers, the name rises, and it '
        'ends on Welcome as drawn', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      // Frame 0: the cover's plain plum, nothing on it.
      final cover = tester.widget<ReturnCover>(find.byType(ReturnCover));
      expect(cover.plum, 1);
      expect(cover.markOpacity, 0);

      await tester.pump();
      expect(find.byType(ReturnCover), findsNothing);
      expect(find.byType(IntroMark), findsOneWidget);
      expect(find.byType(RisingLetters), findsOneWidget);

      await tester.pump(WelcomeIntroSchedule.letter(0).start);
      expect(routerPath(tester), AppRoutes.welcome);

      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);
      expect(find.byType(IntroMark), findsNothing);
      expect(find.byType(RisingLetters), findsNothing);
      expect(find.text(AppConfig.wordmark), findsOneWidget);
      expect(find.byType(CirclesMark), findsOneWidget);
    });

    testWidgets('text never changes size while it plays', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pump();
      final step = AppDurations.durationStagger * 3;
      var at = Duration.zero;
      while (at < WelcomeIntroSchedule.total) {
        await tester.pump(step);
        at += step;
        expectNoTextScales(tester);
      }
      await tester.pumpAndSettle();
    });

    testWidgets('does not play on a later open, and goes straight to '
        'Welcome', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut());
      expect(find.byType(ReturnCover), findsNothing);
      await tester.pump();
      expect(find.byType(IntroMark), findsNothing);
      expect(find.byType(WelcomeScreen), findsOneWidget);
    });

    testWidgets('plays once: back on Welcome after Sign in, and back from '
        'the background, it does not play again', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pumpAndSettle();

      await tester.tap(find.text(strings.welcomeLogIn));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.logIn);
      await tester.tap(find.bySemanticsLabel(strings.topBarBackAlone));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);

      goAwayAndBack(tester);
      await tester.pump();
      expect(find.byType(IntroMark), findsNothing);
      expect(find.byType(ReturnCover), findsNothing);
    });

    testWidgets('with Reduce Motion, nothing moves: Welcome crossfades in '
        'over the fast crossfade', (tester) async {
      reduceMotion(tester);
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pump();
      expect(find.byType(IntroMark), findsNothing);
      expect(find.byType(RisingLetters), findsNothing);
      final fade = find.ancestor(
        of: find.text(AppConfig.wordmark),
        matching: find.byType(FadeTransition),
      );
      expect(fade, findsWidgets);
      expect(tester.widget<FadeTransition>(fade.first).opacity.value, 0);
      expectNoTextScales(tester);

      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(tester.widget<FadeTransition>(fade.first).opacity.value, 1);
      expect(find.text(AppConfig.wordmark), findsOneWidget);
    });
  });

  group('Motion 2 · Launch → Home', () {
    testWidgets('plays on a cold start signed in: the mark gathers on plain '
        'plum, flies onto the top bar mark, and it ends on Home', (
      tester,
    ) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      final first = tester.widget<ReturnCover>(find.byType(ReturnCover));
      expect(first.plum, 1);
      expect(first.markOpacity * first.circles, 0, reason: 'plain plum');

      final flying = await pumpUntil(tester, (c) => c?.landing != null);
      expect(flying!.circles, 1, reason: 'the mark gathered first');
      await tester.pump(ReturnSchedule.flight.length ~/ 2);
      final halfway = tester.widget<ReturnCover>(find.byType(ReturnCover));
      expect(halfway.flight, inExclusiveRange(0, 1));
      expect(halfway.plum, lessThan(1), reason: 'the plum fades over Home');
      expectNoTextScales(tester);

      await tester.pumpAndSettle();
      expect(find.byType(ReturnCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
      expect(find.byType(BrandLockup), findsOneWidget);
    });

    testWidgets('lands exactly on the top bar mark', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      final flying = await pumpUntil(tester, (c) => c?.landing != null);
      final mark = find.descendant(
        of: find.byType(BrandLockup),
        matching: find.byType(CirclesMark),
      );
      final screen = tester.getRect(find.byType(ReturnCover));
      expect(
        screen.center + flying!.landing!.shift,
        offsetMoreOrLessEquals(tester.getCenter(mark)),
      );
      expect(
        LaunchAmounts.returnMark * flying.landing!.scale,
        moreOrLessEquals(tester.getSize(mark).width),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('does not play again on resume or after signing out and in', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(testPeople.first);
      await coldStart(tester, auth: auth);
      await tester.pumpAndSettle();

      goAwayAndBack(tester);
      await tester.pump();
      expect(find.byType(ReturnCover), findsNothing);

      auth.emit(null);
      await tester.pumpAndSettle();
      auth.emit(testPeople.first);
      await tester.pump();
      expect(find.byType(ReturnCover), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(ReturnCover), findsNothing);
    });

    testWidgets('with Reduce Motion it skips the flight: the plum and the '
        'still mark fade out over Home', (tester) async {
      reduceMotion(tester);
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      final cover = tester.widget<ReturnCover>(find.byType(ReturnCover));
      expect(cover.circles, 1, reason: 'the mark never moves');
      expect(cover.lens, 1);
      expect(cover.breath, 0);

      final fading = await pumpUntil(tester, (c) => c == null || c.plum < 1);
      expect(fading!.landing, isNull, reason: 'no flight');
      expect(fading.flight, 0);

      await tester.pump(AppDurations.durationFast);
      await tester.pump();
      expect(find.byType(ReturnCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
    });
  });
}

/// Pumps a `durationStagger` at a time until [done] holds for the launch
/// cover (null once it has gone), and returns it then.
Future<ReturnCover?> pumpUntil(
  WidgetTester tester,
  bool Function(ReturnCover? cover) done,
) async {
  ReturnCover? now() {
    final found = find.byType(ReturnCover);
    return found.evaluate().isEmpty ? null : tester.widget(found);
  }

  for (var i = 0; i < 100 && !done(now()); i++) {
    await tester.pump(AppDurations.durationStagger);
  }
  expect(done(now()), isTrue);
  return now();
}
