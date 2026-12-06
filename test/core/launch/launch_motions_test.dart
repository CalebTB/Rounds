import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/launch/intro_mark.dart';
import 'package:rounds/core/launch/launch_providers.dart';
import 'package:rounds/core/launch/launch_schedule.dart';
import 'package:rounds/core/launch/opening_cover.dart';
import 'package:rounds/core/launch/spinning_mark.dart';
import 'package:rounds/core/launch/rising_letters.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/clock/clock.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/launch/app_switcher_card.dart';
import 'package:rounds/core/widgets/tab_bar/app_tab_bar.dart';
import 'package:rounds/core/widgets/motion/rise_in.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/core/widgets/brand/circles_mark.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_events_repository.dart';
import '../../support/fake_pushes.dart';
import '../../support/router_path.dart';

/// Starts the app cold, as `main.dart` does: [firstOpen] is what the phone
/// said before the first frame.
Future<void> coldStart(
  WidgetTester tester, {
  required FakeAuth auth,
  bool firstOpen = false,
  FakeEventsRepository? events,
  FakeCrewRepository? crew,
  Clock? clock,
  PhoneTimeZone? timeZone,
  FakePushMessages? pushes,
  AppSwitcherCard? card,
}) async {
  usePhone(tester, everydayPhone);
  // The app on fakes, with the first open added to its own overrides: a
  // scope nested around it would not reach the providers it overrides.
  final fakes =
      appOnFakes(
            auth: auth,
            events: events,
            crew: crew,
            clock: clock,
            timeZone: timeZone,
            pushMessages: pushes,
          )
          as ProviderScope;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...fakes.overrides,
        firstOpenProvider.overrideWithValue(firstOpen),
        startUpMotionProvider.overrideWithValue(true),
        if (card != null) appSwitcherCardProvider.overrideWithValue(card),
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

/// The phone's card in the app switcher, counting how often it is lifted.
class FakeSwitcherCard implements AppSwitcherCard {
  int lifts = 0;

  @override
  Future<void> lift() async => lifts++;
}

/// Pumps [length] in steps of [step].
Future<void> pumpFor(
  WidgetTester tester,
  Duration length, [
  Duration step = const Duration(milliseconds: 20),
]) async {
  for (var at = Duration.zero; at < length; at += step) {
    await tester.pump(step);
  }
}

/// The launch's frame now (the cover or the load-in), or null once gone.
OpeningCover? coverNow(WidgetTester tester) {
  final found = find.byType(OpeningCover);
  return found.evaluate().isEmpty ? null : tester.widget(found.first);
}

SpinningMark? markNow(WidgetTester tester) {
  final found = find.byType(SpinningMark);
  return found.evaluate().isEmpty ? null : tester.widget(found.first);
}

/// How clear Home's first rising block is drawn now.
double homeCardOpacity(WidgetTester tester) {
  final rise = find
      .descendant(of: find.byType(HomeScreen), matching: find.byType(RiseIn))
      .first;
  return tester
      .widget<Opacity>(
        find.descendant(of: rise, matching: find.byType(Opacity)).first,
      )
      .opacity;
}

void main() {
  group('Motion 1 · Launch → Welcome', () {
    testWidgets('plays on a first open with nobody signed in: the first '
        'frame is plain plum, then the mark spins and joins, the name rises, '
        'and it ends on Welcome as drawn', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      // Frame 0: the cover's plain plum, nothing on it.
      final cover = tester.widget<OpeningCover>(find.byType(OpeningCover));
      expect(cover.plum, 1);
      expect(cover.open, 0);
      expect(find.byType(SpinningMark), findsNothing);

      await tester.pump();
      expect(find.byType(OpeningCover), findsNothing);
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

    testWidgets('opens with the spin: one steady turn apart, then the '
        'circles join while the last turn eases out', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pump();
      await tester.pump(WelcomeIntroSchedule.spin.length ~/ 2);
      final spinning = markNow(tester)!;
      expect(spinning.turn, moreOrLessEquals(0.5, epsilon: 0.1));
      expect(spinning.join, 0, reason: 'still apart');
      expect(spinning.lens, 0);

      await tester.pump(
        WelcomeIntroSchedule.spin.length ~/ 2 +
            WelcomeIntroSchedule.join.length ~/ 2,
      );
      final joining = markNow(tester)!;
      expect(joining.turn, greaterThan(1));
      expect(joining.join, inExclusiveRange(0, 1));

      await tester.pump(WelcomeIntroSchedule.join.length);
      expect(markNow(tester)!.turn, moreOrLessEquals(2, epsilon: 0.01));
      expect(markNow(tester)!.join, 1);
      await tester.pumpAndSettle();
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
      expect(find.byType(OpeningCover), findsNothing);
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
      await tester.pumpAndSettle();
      expect(find.byType(IntroMark), findsNothing);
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

  group('Motion 25 · Starting up', () {
    testWidgets('plain plum first, then two small circles spin apart', (
      tester,
    ) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      final first = tester.widget<OpeningCover>(find.byType(OpeningCover));
      expect(first.plum, 1);
      expect(first.open, 0);
      expect(markNow(tester)?.appear ?? 0, 0, reason: 'plain plum');

      await tester.pump();
      await tester.pump(StartUpSchedule.turn ~/ 2);
      final mark = markNow(tester)!;
      expect(mark.appear, greaterThan(0));
      expect(mark.turn, moreOrLessEquals(0.5, epsilon: 0.1));
      expect(mark.join, 0);
      expect(mark.lens, 0);
      expectNoTextScales(tester);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('ready at once, it still spins one whole turn, then joins, '
        'opens, and ends on Home with the tab bar and the cards risen', (
      tester,
    ) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      await tester.pump();
      var spun = Duration.zero;
      while (markNow(tester)!.join == 0 && spun < StartUpSchedule.turn * 3) {
        await tester.pump(AppDurations.durationStagger);
        spun += AppDurations.durationStagger;
      }
      expect(markNow(tester)!.join, greaterThan(0));
      expect(
        spun,
        greaterThanOrEqualTo(
          StartUpSchedule.turn - AppDurations.durationStagger,
        ),
        reason: 'never stops short of one turn',
      );
      expect(
        spun,
        lessThan(StartUpSchedule.turn * 2),
        reason: 'ready, so it finishes with the first turn',
      );
      // Home's cards are held unseen until the overlap opens.
      expect(coverNow(tester)!.open, 0);
      expect(homeCardOpacity(tester), 0);

      await pumpFor(tester, StartUpSchedule.finish + AppDurations.durationBase);
      expect(find.byType(OpeningCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
      expect(find.byType(AppTabBar), findsOneWidget);
      await tester.pumpAndSettle();
      expect(homeCardOpacity(tester), 1);
    });

    testWidgets('the cards hold until the opening starts, then rise with it', (
      tester,
    ) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      await tester.pump();
      // Until the circles have joined and the opening has not begun.
      while (markNow(tester)!.join < 1) {
        await tester.pump(AppDurations.durationStagger);
      }
      expect(coverNow(tester)!.open, 0);
      expect(homeCardOpacity(tester), 0);
      while (coverNow(tester)!.open == 0) {
        await tester.pump(AppDurations.durationStagger);
      }
      await tester.pump(AppDurations.durationBase);
      expect(homeCardOpacity(tester), greaterThan(0));
      await tester.pumpAndSettle();
    });

    testWidgets('on slow data the spin holds across turns, joins only once '
        'Home has its read, and then finishes', (tester) async {
      final events = FakeEventsRepository.forCrew(
        FakeCrewRepository.allInOneGroup(
          caller: () => testPeople.first.id,
          clock: FakeClock(testToday),
        ),
        caller: () => testPeople.first.id,
        clock: FakeClock(testToday),
        zone: const SystemTimeZone(),
      );
      events.hold = Completer<void>();
      await coldStart(
        tester,
        auth: FakeAuth.signedInAs(testPeople.first),
        events: events,
      );
      await tester.pump();
      final seen = <double>[];
      for (var i = 0; i < 160; i++) {
        await tester.pump(AppDurations.durationStagger);
        final mark = markNow(tester)!;
        expect(mark.join, 0, reason: 'not ready: the circles stay apart');
        expect(mark.lens, 0);
        seen.add(mark.turn);
      }
      // Several turns: the turn wrapped round more than once.
      final wraps = [
        for (var i = 1; i < seen.length; i++)
          if (seen[i] < seen[i - 1]) i,
      ];
      expect(wraps.length, greaterThanOrEqualTo(2));
      expect(routerPath(tester), AppRoutes.home);

      events.hold!.complete();
      await pumpFor(tester, StartUpSchedule.turn);
      expect(markNow(tester)!.join, greaterThan(0));
      await pumpFor(tester, StartUpSchedule.finish);
      await tester.pumpAndSettle();
      expect(find.byType(OpeningCover), findsNothing);
    });

    testWidgets('data that never comes: the spin gives up at the cap, on a '
        'turn\'s end, and opens anyway', (tester) async {
      final events = FakeEventsRepository.forCrew(
        FakeCrewRepository.allInOneGroup(
          caller: () => testPeople.first.id,
          clock: FakeClock(testToday),
        ),
        caller: () => testPeople.first.id,
        clock: FakeClock(testToday),
        zone: const SystemTimeZone(),
      );
      events.hold = Completer<void>();
      await coldStart(
        tester,
        auth: FakeAuth.signedInAs(testPeople.first),
        events: events,
      );
      await tester.pump();
      await pumpFor(tester, StartUpSchedule.holdAtMost - StartUpSchedule.turn);
      expect(markNow(tester)!.join, 0);
      await pumpFor(tester, StartUpSchedule.turn * 2);
      expect(markNow(tester)?.join ?? 1, greaterThan(0));
      await pumpFor(tester, StartUpSchedule.finish);
      expect(find.byType(OpeningCover), findsNothing);
      events.hold!.complete();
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
      // Only the load-in's own still logo, never the spin.
      expect(markNow(tester)?.turn ?? 0, 0);
      await tester.pumpAndSettle();
      expect(find.byType(SpinningMark), findsNothing);

      auth.emit(null);
      await tester.pumpAndSettle();
      auth.emit(testPeople.first);
      await tester.pump();
      expect(find.byType(OpeningCover), findsNothing);
      await tester.pumpAndSettle();
      expect(find.byType(OpeningCover), findsNothing);
    });

    testWidgets('with Reduce Motion nothing spins: the still joined mark, '
        'then the fast crossfade onto Home', (tester) async {
      reduceMotion(tester);
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      await tester.pump();
      await tester.pump(AppDurations.durationStagger);
      final still = markNow(tester)!;
      expect(still.turn, 0);
      expect(still.join, 1);
      expect(still.lens, 1);

      final fading = coverNow(tester);
      await pumpFor(tester, AppDurations.durationFast ~/ 2);
      final mid = coverNow(tester) ?? fading!;
      expect(mid.open, 0, reason: 'no opening');
      expect(mid.plum, lessThanOrEqualTo(1));

      await tester.pump(AppDurations.durationFast * 2);
      await tester.pump();
      expect(find.byType(OpeningCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
    });
  });
}
