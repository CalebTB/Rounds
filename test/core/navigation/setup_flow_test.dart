// The setup gate through the real router, on fake repositories: where a
// signed-in person lands, and how they move from Your profile to Pay links
// to Join or start a group to Home (Done when: "A brand-new test person is
// walked through Your profile, then Join or start a group, and lands on
// Home"; Pay links is step 2 of 3 since Sprint 10).
//
// These tests are about the gate and the router, so they do what the
// screens' buttons do: save or start through the repository, tell the
// gate, and, for Continue, go to Pay links, and for its Skip, to Join. The same walk typed and tapped on
// the real screens is test/core/setup/brand_new_walk_test.dart.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/navigation/tab_bar_arrival.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_screen.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/push_transition.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/profile_providers.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';

final taylor = testPeople[6];
final sam = testPeople[0];

/// Taylor signed in with no group, and no profile unless [withProfile], as
/// on a cold start after Your profile was saved; and a group of Sam's to
/// join with the code K7Q2XM.
({FakeAuth auth, FakeProfileRepository profiles, FakeCrewRepository crew})
brandNew({bool withProfile = false}) {
  final auth = FakeAuth.signedInAs(taylor);
  final profiles = FakeProfileRepository(
    withProfile: [sam.id, if (withProfile) taylor.id],
  );
  final crew = FakeCrewRepository(
    caller: () => auth.current?.id,
    profiles: profiles,
  );
  final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
  crew.addInvite(sams, 'K7Q2XM', expiresAt: DateTime(2026, 12, 5, 11, 35));
  return (auth: auth, profiles: profiles, crew: crew);
}

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

GoRouter routerOf(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).last));

/// What Your profile's Continue will do: push Pay links over it. Unless
/// [settle] is false, it waits for the push to finish.
Future<void> continueFromProfile(
  WidgetTester tester, {
  bool settle = true,
}) async {
  final container = containerOf(tester);
  await container
      .read(profileRepositoryProvider)
      .saveProfile(
        taylor.id,
        ProfileDraft(firstName: 'Taylor ', birthMonth: 3, birthDay: 9),
      );
  container.read(setupGateProvider.notifier).profileSaved();
  routerOf(tester).go(AppRoutes.payLinksAfterProfile);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// What Pay links' Skip will do: push Join or start over it. Unless
/// [settle] is false, it waits for the push to finish.
Future<void> skipPayLinks(WidgetTester tester, {bool settle = true}) async {
  routerOf(tester).go(AppRoutes.joinAfterProfile);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

/// Where [screen]'s left edge is, and how bright it is drawn.
({double x, double brightness}) lookOf(WidgetTester tester, Type screen) {
  final found = find.byType(screen, skipOffstage: false);
  final dims = tester.widgetList<Dim>(
    find.ancestor(of: found, matching: find.byType(Dim, skipOffstage: false)),
  );
  return (
    x: tester.getTopLeft(found).dx,
    brightness: dims.fold(1.0, (all, dim) => all * dim.brightness),
  );
}

/// How far left a screen underneath drifts on the everyday phone.
final drifted = MotionAmounts.pushUnderShift * everydayPhone.size.width;

/// What Join or start a group's Create will do.
Future<void> startTheUsuals(WidgetTester tester) async {
  final container = containerOf(tester);
  final id = await container
      .read(crewRepositoryProvider)
      .startGroup('The Usuals');
  container.read(setupGateProvider.notifier).groupEntered(id);
}

void expectOnlyScreen(Type screen) {
  for (final other in [
    SetupScreen,
    YourProfileScreen,
    PayLinksScreen,
    JoinOrStartScreen,
    HomeScreen,
  ]) {
    expect(
      find.byType(other),
      other == screen ? findsOneWidget : findsNothing,
      reason: '$other',
    );
  }
}

void main() {
  testWidgets('a brand-new person goes Your profile, then Pay links, then '
      'Join or start, then Home', (tester) async {
    final semantics = tester.ensureSemantics();
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );

    // Your profile: step 1 of 3, no tab bar, nothing to go back to.
    expectOnlyScreen(YourProfileScreen);
    expect(find.text(strings.profileTitle), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(1, 3)), findsOneWidget);
    expect(find.byType(TopBarBackArrow), findsNothing);

    // Continue pushes Pay links over it: step 2 of 3, back to Your profile.
    await continueFromProfile(tester);
    expectOnlyScreen(PayLinksScreen);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsOneWidget);
    expect(find.text(strings.payLinksTitle), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(2, 3)), findsOneWidget);
    expect(
      find.bySemanticsLabel(strings.topBarBack(strings.profileName)),
      findsOneWidget,
    );
    expect(world.profiles.latest(taylor.id)?.firstName, 'Taylor');

    // Skip pushes Join or start over Pay links: step 3 of 3.
    await skipPayLinks(tester);
    expectOnlyScreen(JoinOrStartScreen);
    expect(find.byType(PayLinksScreen, skipOffstage: false), findsOneWidget);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsOneWidget);
    expect(find.text(strings.joinTitle), findsOneWidget);
    expect(find.byType(AppTabBar), findsNothing);
    expect(find.bySemanticsLabel(strings.stepDotsLabel(3, 3)), findsOneWidget);

    // Its back arrow returns to Pay links, whose back arrow returns to Your
    // profile, and Continue again works.
    expect(
      find.bySemanticsLabel(strings.topBarBack(strings.payLinksName)),
      findsOneWidget,
    );
    await tester.tap(find.byType(TopBarBackArrow));
    await tester.pumpAndSettle();
    expectOnlyScreen(PayLinksScreen);
    await tester.tap(find.byType(TopBarBackArrow));
    await tester.pumpAndSettle();
    expectOnlyScreen(YourProfileScreen);
    await continueFromProfile(tester);
    expectOnlyScreen(PayLinksScreen);
    await skipPayLinks(tester);
    expectOnlyScreen(JoinOrStartScreen);
    expect(world.profiles.saved, hasLength(2));

    // Starting a group moves on to Home, which can't go back to setup.
    await startTheUsuals(tester);
    await tester.pumpAndSettle();
    expectOnlyScreen(HomeScreen);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
    expect(find.byType(PayLinksScreen, skipOffstage: false), findsNothing);
    expect(find.byType(JoinOrStartScreen, skipOffstage: false), findsNothing);
    expect(find.byType(AppTabBar), findsOneWidget);
    expect(routerOf(tester).canPop(), isFalse);
    expect(world.crew.groupOf(taylor.id), isNotNull);
    expect(
      containerOf(tester).read(currentGroupIdProvider),
      world.crew.groupOf(taylor.id),
    );
    semantics.dispose();
  });

  testWidgets('joining by code lands on Home too', (tester) async {
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    await continueFromProfile(tester);
    await skipPayLinks(tester);

    final container = containerOf(tester);
    final id = await container.read(crewRepositoryProvider).joinGroup('k7q2xm');
    container.read(setupGateProvider.notifier).groupEntered(id);
    await tester.pumpAndSettle();

    expectOnlyScreen(HomeScreen);
    expect(world.crew.groupOf(taylor.id), world.crew.groupOf(sam.id));
  });

  testWidgets('leaving Join is a durationFast fade, and the first Home plays '
      'the arrival once', (tester) async {
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    await continueFromProfile(tester);
    await skipPayLinks(tester);
    await startTheUsuals(tester);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);

    // The tabs fade in over Join; nothing slides.
    final fade = tester
        .widgetList<FadeTransition>(
          find.ancestor(
            of: find.byType(AppShell),
            matching: find.byType(FadeTransition),
          ),
        )
        .map((f) => f.opacity.value);
    expect(fade.any((o) => o > 0 && o < 1), isTrue, reason: '$fade');
    expect(
      find.ancestor(
        of: find.byType(AppShell),
        matching: find.byType(AppPushTransition),
      ),
      findsNothing,
    );

    // The shell saw the first arrival: its tab bar slides up.
    final arrival = tester.widget<TabBarArrival>(find.byType(TabBarArrival));
    expect(arrival.arriving, isTrue);

    // Home took the signal, so a later Home is the normal one, and played
    // the arrival: its blocks rise in and "You're in" lands.
    final signal = containerOf(tester).read(firstArrivalProvider);
    expect(signal.pending, isFalse);
    final blocks = tester.widgetList<RiseIn>(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(RiseIn),
      ),
    );
    expect(blocks, isNotEmpty);
    expect(blocks.map((block) => block.play), everyElement(isTrue));
    await tester.pump(
      AppDurations.durationFast +
          AppDurations.durationStagger * 3 +
          AppDurations.durationBase * 2,
    );
    expect(find.text(strings.homeNewYoureIn('The Usuals')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(signal.take(), isFalse);
  });

  testWidgets('Pay links pushes over Your profile, which drifts left and '
      'dims, and comes back on Back (Motion 10)', (tester) async {
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    expect(lookOf(tester, YourProfileScreen), (x: 0.0, brightness: 1.0));

    await continueFromProfile(tester, settle: false);
    await tester.pump(AppDurations.durationBase ~/ 2);
    final halfway = lookOf(tester, YourProfileScreen);
    expect(halfway.x, inExclusiveRange(drifted, 0));
    expect(
      halfway.brightness,
      inExclusiveRange(MotionAmounts.pushUnderBrightness, 1),
    );
    expect(
      lookOf(tester, PayLinksScreen).x,
      inExclusiveRange(0, everydayPhone.size.width),
    );

    await tester.pumpAndSettle();
    final covered = lookOf(tester, YourProfileScreen);
    expect(covered.x, closeTo(drifted, 0.5));
    expect(covered.brightness, MotionAmounts.pushUnderBrightness);

    await tester.tap(find.byType(TopBarBackArrow));
    await tester.pump();
    await tester.pump(AppDurations.durationBase ~/ 2);
    final returning = lookOf(tester, YourProfileScreen);
    expect(returning.x, inExclusiveRange(drifted, 0));
    expect(
      returning.brightness,
      inExclusiveRange(MotionAmounts.pushUnderBrightness, 1),
    );

    await tester.pumpAndSettle();
    expectOnlyScreen(YourProfileScreen);
    expect(lookOf(tester, YourProfileScreen), (x: 0.0, brightness: 1.0));
  });

  testWidgets('on iPhone the back swipe from Pay links brings Your profile '
      'back with the finger', (tester) async {
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    await continueFromProfile(tester);

    final width = everydayPhone.size.width;
    final middle = everydayPhone.size.height / 2;
    final finger = await tester.startGesture(Offset(AppSpacing.space1, middle));
    await finger.moveBy(const Offset(AppSpacing.space8, 0));
    await tester.pump();
    await finger.moveBy(Offset(width / 4, 0));
    await tester.pump();
    final following = lookOf(tester, YourProfileScreen);
    expect(following.x, inExclusiveRange(drifted, 0));
    expect(
      following.brightness,
      inExclusiveRange(MotionAmounts.pushUnderBrightness, 1),
    );

    await finger.moveBy(Offset(width / 2, 0));
    await finger.up();
    await tester.pumpAndSettle();
    expectOnlyScreen(YourProfileScreen);
    expect(lookOf(tester, YourProfileScreen), (x: 0.0, brightness: 1.0));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a cold start with a profile and no group opens on Join, the '
      'only step left, with no back arrow (decision 17)', (tester) async {
    final semantics = tester.ensureSemantics();
    final world = brandNew(withProfile: true);
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );

    expectOnlyScreen(JoinOrStartScreen);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
    expect(find.byType(AppTabBar), findsNothing);
    expect(routerOf(tester).canPop(), isFalse);

    // Its top bar is there, step 3 of 3, with nothing to go back to.
    expect(find.bySemanticsLabel(strings.stepDotsLabel(3, 3)), findsOneWidget);
    expect(find.byType(TopBarBackArrow), findsNothing);
    expect(
      find.bySemanticsLabel(strings.topBarBack(strings.payLinksName)),
      findsNothing,
    );
    expect(find.bySemanticsLabel(strings.topBarBackAlone), findsNothing);
    semantics.dispose();
  });

  testWidgets('on a cold start the phone\'s own back on Join leaves the app '
      'and doesn\'t open Your profile (decision 17)', (tester) async {
    final world = brandNew(withProfile: true);
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    final asked = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      asked.add(call.method);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    // Nothing in the app takes the back, so the phone closes the app.
    expect(await tester.binding.handlePopRoute(), isFalse);
    expect(asked, contains('SystemNavigator.pop'));
    await tester.pumpAndSettle();
    expectOnlyScreen(JoinOrStartScreen);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
  });

  testWidgets('on iPhone a back swipe on a cold-start Join leaves it where it '
      'is, with no Your profile behind it (decision 17)', (tester) async {
    final world = brandNew(withProfile: true);
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );

    final width = everydayPhone.size.width;
    final middle = everydayPhone.size.height / 2;
    final finger = await tester.startGesture(Offset(AppSpacing.space1, middle));
    await finger.moveBy(const Offset(AppSpacing.space8, 0));
    await tester.pump();
    await finger.moveBy(Offset(width / 2, 0));
    await tester.pump();
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
    expect(lookOf(tester, JoinOrStartScreen), (x: 0.0, brightness: 1.0));

    await finger.up();
    await tester.pumpAndSettle();
    expectOnlyScreen(JoinOrStartScreen);
    expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
    expect(lookOf(tester, JoinOrStartScreen), (x: 0.0, brightness: 1.0));
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a fade over a setup place leaves it still: the tabs fade in '
      'over Join without it drifting or dimming', (tester) async {
    final world = brandNew(withProfile: true);
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    await startTheUsuals(tester);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);

    expect(find.byType(AppShell), findsOneWidget);
    expect(lookOf(tester, JoinOrStartScreen), (x: 0.0, brightness: 1.0));
    await tester.pumpAndSettle();
    expectOnlyScreen(HomeScreen);
  });

  testWidgets('someone in a group opens on Home, with no arrival', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));

    expectOnlyScreen(HomeScreen);
    expect(
      tester.widget<TabBarArrival>(find.byType(TabBarArrival)).arriving,
      isFalse,
    );
  });

  testWidgets('while it looks, nothing shows until LoadingTiming.quietFor, '
      'then the circles loader', (tester) async {
    final profiles = FakeProfileRepository.everyone()..hold = Completer();
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(sam),
      profiles: profiles,
      settle: false,
    );
    expectOnlyScreen(SetupScreen);
    Visibility quiet() => tester.widget<Visibility>(
      find.descendant(
        of: find.byType(QuietStart),
        matching: find.byType(Visibility),
      ),
    );
    expect(find.byType(CirclesLoader), findsOneWidget);
    expect(quiet().visible, isFalse);

    await tester.pump(LoadingTiming.quietFor);
    expect(quiet().visible, isTrue);
    expect(find.bySemanticsLabel(strings.loadingLabel), findsOneWidget);

    profiles.hold!.complete();
    await tester.pumpAndSettle();
    expectOnlyScreen(HomeScreen);
  });

  testWidgets('a failed look-up shows the error state; Try again goes on', (
    tester,
  ) async {
    final profiles = FakeProfileRepository.everyone()
      ..lookUpError = Exception('offline');
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), profiles: profiles);

    expectOnlyScreen(SetupScreen);
    expect(find.byType(ErrorState), findsOneWidget);
    expect(find.text(strings.setupFailedTitle), findsOneWidget);
    expect(find.text(strings.setupFailedMessage), findsOneWidget);

    profiles.lookUpError = null;
    await tester.tap(find.text(strings.errorStateTryAgain));
    await tester.pumpAndSettle();
    expectOnlyScreen(HomeScreen);
  });

  testWidgets('signing out from the setup steps returns to Welcome', (
    tester,
  ) async {
    final world = brandNew();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );
    expectOnlyScreen(YourProfileScreen);

    world.auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(YourProfileScreen), findsNothing);
  });
}
