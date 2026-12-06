// Sprint 14, Dark mode: its "Done when" list, line by line. What only a real
// phone can show is in docs/sprints/sprint-14-phone-steps.md.
//
//   1. every screen walked in dark          -> phone only (step 1)
//   2. light <-> dark with Rounds open      -> group 2 (the Control Centre: phone)
//   3. contrast                             -> test/theme/token_contrast_test.dart
//   4. the QR still scans in dark           -> group 4 (a camera: phone)
//   5. nothing asks "is it dark?"           -> group 5; scripts/check_dart.py
//      rejects it on write, and scripts/selftest.py proves that ("a dark check")
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/sign_in_method.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/launch/launch_schedule.dart';
import 'package:rounds/core/launch/opening_cover.dart';
import 'package:rounds/core/launch/spinning_mark.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/core/pushes/push_target.dart';
import 'package:rounds/core/clock/phone_time_zone.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/tab_bar/app_tab_bar.dart';
import 'package:rounds/features/crew/invite_qr_card.dart';
import 'package:rounds/features/sign_in/apple_sign_in_button.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../core/launch/launch_motions_test.dart'
    show
        FakeSwitcherCard,
        coldStart,
        coverNow,
        homeCardOpacity,
        markNow,
        pumpFor,
        reduceMotion;
import '../features/event/event_test_kit.dart';
import '../features/sign_in/sign_in_test_world.dart';
import '../support/app_harness.dart';
import '../support/fake_apple_sign_in.dart';
import '../support/fake_auth.dart';
import '../support/fake_clock.dart';
import '../support/fake_crew_repository.dart';
import '../support/fake_events_repository.dart';
import '../support/fake_pushes.dart';
import '../support/router_path.dart';

void dark(WidgetTester tester) =>
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

void light(WidgetTester tester) =>
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;

/// The style the root `AnnotatedRegion` hands the phone's bars.
SystemUiOverlayStyle? rootBars(WidgetTester tester) {
  final regions = find.byType(AnnotatedRegion<SystemUiOverlayStyle>);
  return tester
      .widget<AnnotatedRegion<SystemUiOverlayStyle>>(regions.first)
      .value;
}

/// Apple's button on the theme [mode] picks, in a bare app.
Future<void> pumpAppleButton(WidgetTester tester, ThemeMode mode) async {
  usePhone(tester, everydayPhone);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appleSignInProvider.overrideWithValue(FakeAppleSignIn())],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: Center(child: AppleSignInButton())),
      ),
    ),
  );
}

SignInWithAppleButtonStyle appleStyle(WidgetTester tester) => tester
    .widget<SignInWithAppleButton>(find.byType(SignInWithAppleButton))
    .style;

void main() {
  group('2. switching the phone between light and dark changes it at once', () {
    testWidgets(
      'colours, bars and the keyboard follow, in one frame, both ways',
      (tester) async {
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        light(tester);
        final world = SignInWorld();
        await world.open(tester);
        await tester.tap(find.text(strings.welcomeContinueWithEmail));
        await tester.pumpAndSettle();

        BuildContext screen() => tester.element(find.byType(Scaffold).last);
        EditableText field() =>
            tester.widget<EditableText>(find.byType(EditableText).first);

        expect(screen().colors, AppColors.light);
        expect(rootBars(tester), SystemBars.onLight);
        expect(field().keyboardAppearance, Brightness.light);

        dark(tester);
        await tester.pump(); // one frame, no settling
        expect(screen().colors, AppColors.dark);
        expect(Theme.of(screen()).scaffoldBackgroundColor, AppColors.dark.bg);
        expect(rootBars(tester), SystemBars.onDark);
        expect(field().keyboardAppearance, Brightness.dark);

        light(tester);
        await tester.pump();
        expect(screen().colors, AppColors.light);
        expect(Theme.of(screen()).scaffoldBackgroundColor, AppColors.light.bg);
        expect(rootBars(tester), SystemBars.onLight);
        expect(field().keyboardAppearance, Brightness.light);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a signed-in Home follows too, with nothing left behind', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      light(tester);
      await pumpApp(tester, auth: FakeAuth.signedInAs(testPeople[0]));
      await tester.pumpAndSettle();
      dark(tester);
      await tester.pump();
      for (final e in tester.elementList(find.byType(Scaffold))) {
        expect(Theme.of(e).scaffoldBackgroundColor, AppColors.dark.bg);
        expect(e.colors, AppColors.dark);
      }
      expect(rootBars(tester), SystemBars.onDark);
    });
  });

  group('3. contrast', () {
    test('is test/theme/token_contrast_test.dart', () {
      expect(File('test/theme/token_contrast_test.dart').existsSync(), isTrue);
    });
  });

  group('4. the QR still scans with the phone in dark', () {
    testWidgets('modules stay plum on the light surface; the hint goes dark', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      usePhone(tester, everydayPhone);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: InviteQrCard(code: 'K7Q2XM', groupName: 'The Usuals'),
          ),
        ),
      );
      await tester.pump();

      final qr = tester.widget<QrImageView>(find.byType(QrImageView));
      expect(qr.eyeStyle.color, AppColors.light.plum);
      expect(qr.dataModuleStyle.color, AppColors.light.plum);
      expect(qr.backgroundColor, AppColors.light.surface);
      final tile = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(QrImageView),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect((tile.decoration as BoxDecoration).color, AppColors.light.surface);

      final hint = tester.widget<Text>(find.text(strings.crewInviteLinkQrHint));
      expect(hint.style!.color, AppColors.dark.textMuted);
    });
  });

  group('5. no widget asks whether the theme is dark', () {
    test('no file under lib/ checks for dark mode', () {
      final ask = RegExp(
        r'\bBrightness\.dark\b|\.brightness\s*==|\bisDark\w*\b',
      );
      // The theme's own files and the system bars name the two looks.
      const allowed = ['lib/core/theme/', 'lib/l10n/generated/'];
      final hits = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (allowed.any(f.path.startsWith)) continue;
        if (ask.hasMatch(f.readAsStringSync())) hits.add(f.path);
      }
      expect(hits, isEmpty);
    });
  });

  group('Welcome, the launch cover and Apple stay as the boards draw them', () {
    testWidgets('Welcome in dark is on light plum, with a white Apple button', (
      tester,
    ) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      await SignInWorld().open(
        tester,
        methods: [SignInMethod.email, SignInMethod.apple],
      );
      await tester.pumpAndSettle();

      final welcome = find.byType(WelcomeScreen);
      final scaffold = tester.widget<Scaffold>(
        find.descendant(of: welcome, matching: find.byType(Scaffold)).first,
      );
      expect(scaffold.backgroundColor, AppColors.light.plum);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.white);
    });

    testWidgets('the launch cover is on light plum in dark', (tester) async {
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      dark(tester);
      // A cold start as `main.dart` makes it, so Motion 25's cover shows.
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople[0]));
      await tester.pump();
      final cover = tester.element(find.byType(OpeningCover));
      expect(cover.colors, AppColors.light);
      expect(cover.colors.plum, AppColors.light.plum);
      // Let the cover finish so no timer is left.
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('Apple\'s button is black in light', (tester) async {
      await pumpAppleButton(tester, ThemeMode.light);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.black);
    });

    testWidgets('Apple\'s button is white in dark', (tester) async {
      await pumpAppleButton(tester, ThemeMode.dark);
      expect(appleStyle(tester), SignInWithAppleButtonStyle.white);
    });
  });
  group('the launch', () {
    // Phone steps (docs/sprints/sprint-14-phone-steps.md), not tests: the
    // plum logo card in the app switcher on iPhone and Android, the share
    // sheet and a real permission prompt leaving the plum down, and the
    // feel of the spin on a real phone. Everything the app itself does is
    // below.

    testWidgets('fresh install: the mark spins, connects, and Welcome builds '
        'as it does today', (tester) async {
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pump();
      await tester.pump(WelcomeIntroSchedule.spin.length ~/ 2);
      expect(markNow(tester)!.turn, greaterThan(0));
      expect(markNow(tester)!.join, 0);
      await tester.pump(
        WelcomeIntroSchedule.spin.length ~/ 2 +
            WelcomeIntroSchedule.join.length,
      );
      expect(markNow(tester)!.join, 1);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(find.text(AppConfig.wordmark), findsOneWidget);
    });

    testWidgets('cold start signed in: the mark spins until Home is ready, '
        'then opens onto Home with the tab bar up and the cards risen', (
      tester,
    ) async {
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      await tester.pump();
      expect(markNow(tester)!.join, 0);
      await pumpFor(tester, StartUpSchedule.turn ~/ 2);
      expect(markNow(tester)!.join, 0, reason: 'a whole turn first');
      expect(homeCardOpacity(tester), 0, reason: 'held unseen before the cue');
      await pumpFor(tester, StartUpSchedule.turn * 2);
      await tester.pumpAndSettle();
      expect(find.byType(OpeningCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
      expect(find.byType(AppTabBar), findsOneWidget);
      expect(homeCardOpacity(tester), 1);
    });

    testWidgets('slow data: the spin holds, the circles stay apart across '
        'turns, and it never stops short of one turn once Home is ready', (
      tester,
    ) async {
      final clock = FakeClock(testToday);
      final crew = FakeCrewRepository.allInOneGroup(
        caller: () => testPeople.first.id,
        clock: clock,
      );
      final events = FakeEventsRepository.forCrew(
        crew,
        caller: () => testPeople.first.id,
        clock: clock,
        zone: const SystemTimeZone(),
      )..hold = Completer<void>();
      await coldStart(
        tester,
        auth: FakeAuth.signedInAs(testPeople.first),
        events: events,
        crew: crew,
        clock: clock,
      );
      await tester.pump();
      final joins = <double>[];
      for (
        var at = Duration.zero;
        at < StartUpSchedule.turn * 3;
        at += AppDurations.durationStagger
      ) {
        await tester.pump(AppDurations.durationStagger);
        joins.add(markNow(tester)!.join);
      }
      expect(joins.every((join) => join == 0), isTrue);

      // Ready part way through a turn: the join waits for that turn's end.
      events.hold!.complete();
      await tester.pump();
      await tester.pump();
      expect(markNow(tester)!.join, 0);
      await pumpFor(tester, StartUpSchedule.turn);
      expect(markNow(tester)!.join, greaterThan(0));
      await tester.pumpAndSettle();
      expect(find.byType(OpeningCover), findsNothing);
    });

    group('coming back', () {
      /// Signed in, up on Home, with a clock the test moves and a card the
      /// test counts.
      Future<
        ({EventWorld world, FakePushMessages pushes, FakeSwitcherCard card})
      >
      openOnHome(WidgetTester tester) async {
        final world = EventWorld(taylor);
        final pushes = FakePushMessages();
        final card = FakeSwitcherCard();
        await coldStart(
          tester,
          auth: world.auth,
          crew: world.crew,
          events: world.events,
          clock: world.clock,
          timeZone: zone,
          pushes: pushes,
          card: card,
        );
        await tester.pumpAndSettle();
        expect(routerPath(tester), AppRoutes.home);
        expect(find.byType(OpeningCover), findsNothing);
        return (world: world, pushes: pushes, card: card);
      }

      void leave(WidgetTester tester) {
        for (final state in const [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      void comeBack(WidgetTester tester) {
        for (final state in const [
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
      }

      testWidgets('after two minutes away the plum goes up on leaving, the '
          'card comes down, and the load-in opens onto the screen', (
        tester,
      ) async {
        final it = await openOnHome(tester);
        leave(tester);
        await tester.pump();
        expect(coverNow(tester)!.plum, 1, reason: 'the plum is up');
        expect(markNow(tester)!.join, 1);

        it.world.clock.current = it.world.clock.current.add(
          const Duration(minutes: 2),
        );
        comeBack(tester);
        await tester.pump();
        await tester.pump();
        expect(it.card.lifts, 1);
        await pumpFor(tester, LoadInSchedule.hold ~/ 2);
        expect(coverNow(tester)!.open, 0, reason: 'the logo holds a beat');

        await pumpFor(
          tester,
          LoadInSchedule.hold ~/ 2 + LoadInSchedule.open.length ~/ 2,
        );
        final opening = coverNow(tester)!;
        expect(opening.open, inExclusiveRange(0, 1));
        expect(opening.plum, 1, reason: 'opens, no crossfade');

        await tester.pumpAndSettle();
        expect(find.byType(OpeningCover), findsNothing);
        expect(routerPath(tester), AppRoutes.home);
      });

      testWidgets('after ten seconds away no opening plays: the plum only '
          'lifts, on the fast crossfade', (tester) async {
        final it = await openOnHome(tester);
        leave(tester);
        await tester.pump();
        it.world.clock.current = it.world.clock.current.add(
          const Duration(seconds: 10),
        );
        comeBack(tester);
        await tester.pump();
        await pumpFor(
          tester,
          LoadInSchedule.hold + AppDurations.durationFast ~/ 2,
        );
        final fading = coverNow(tester)!;
        expect(fading.open, 0);
        expect(fading.plum, lessThan(1));
        expect(it.card.lifts, 1);
        await tester.pump(AppDurations.durationFast);
        await tester.pump();
        expect(find.byType(OpeningCover), findsNothing);
      });

      testWidgets('a push tapped after a minute away goes straight to its '
          'screen, with no load-in', (tester) async {
        final it = await openOnHome(tester);
        final id = it.world.friendsgiving();
        leave(tester);
        await tester.pump();
        it.world.clock.current = it.world.clock.current.add(
          const Duration(minutes: 2),
        );
        it.pushes.tap(PushTarget(kind: PushKind.reminder, eventId: id));
        comeBack(tester);
        await tester.pump();
        await pumpFor(
          tester,
          LoadInSchedule.hold + AppDurations.durationFast ~/ 2,
        );
        final fading = coverNow(tester)!;
        expect(fading.open, 0, reason: 'no load-in');
        expect(fading.plum, lessThan(1));
        await tester.pumpAndSettle();
        expect(routerPath(tester), AppRoutes.eventOn(AppRoutes.home, id));
      });

      testWidgets('Control Center or a permission prompt (inactive and back) '
          'brings up no plum', (tester) async {
        final it = await openOnHome(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byType(OpeningCover), findsNothing);
        it.world.clock.current = it.world.clock.current.add(
          const Duration(minutes: 5),
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(LoadInSchedule.total);
        expect(find.byType(OpeningCover), findsNothing);
        expect(it.card.lifts, 0);
      });

      testWidgets('with Reduce Motion, two minutes away is the fast '
          'crossfade, not the load-in', (tester) async {
        reduceMotion(tester);
        final it = await openOnHome(tester);
        leave(tester);
        await tester.pump();
        it.world.clock.current = it.world.clock.current.add(
          const Duration(minutes: 2),
        );
        comeBack(tester);
        await tester.pump();
        await pumpFor(
          tester,
          LoadInSchedule.hold + AppDurations.durationFast ~/ 2,
        );
        final fading = coverNow(tester)!;
        expect(fading.open, 0);
        expect(fading.plum, lessThan(1));
        await tester.pump(AppDurations.durationFast);
        await tester.pump();
        expect(find.byType(OpeningCover), findsNothing);
      });
    });

    testWidgets('with Reduce Motion, Welcome and the cold start are a fast '
        'crossfade, with nothing spinning', (tester) async {
      reduceMotion(tester);
      await coldStart(tester, auth: FakeAuth.signedOut(), firstOpen: true);
      await tester.pump();
      expect(find.byType(SpinningMark), findsNothing);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);

      await tester.pumpWidget(const SizedBox());
      await coldStart(tester, auth: FakeAuth.signedInAs(testPeople.first));
      await tester.pump();
      await tester.pump(AppDurations.durationStagger);
      expect(markNow(tester)!.turn, 0);
      expect(markNow(tester)!.join, 1);
      await pumpFor(tester, StartUpSchedule.turn);
      expect(find.byType(OpeningCover), findsNothing);
      expect(routerPath(tester), AppRoutes.home);
    });

    test('nothing still looks for the top bar\'s mark', () {
      final users = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.path == 'lib/core/launch/home_mark_finder.dart') continue;
        if (f.readAsStringSync().contains('findHomeMark')) users.add(f.path);
      }
      expect(users, isEmpty);
    });
  });
}
