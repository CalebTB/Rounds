// Motion 23 · First arrival on Home: the first Home after starting or
// joining a group rises in block by block, then "You're in" lands with the
// phone's success haptic (decision 21). Every later Home is the normal tab.
// With Reduce Motion it crossfades in as one piece and the toast still
// shows.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/toast/toast_entrance.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/home/arrival_welcome.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/home_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/reachable.dart';
import 'home_support.dart';

final taylor = testPeople[6];

/// When the toast lands after Home's content shows: once the tab bar's
/// slide is over.
final landsAfter =
    AppDurations.durationFast +
    AppDurations.durationStagger * 3 +
    AppDurations.durationBase;

final youreIn = strings.homeNewYoureIn(usuals);

ProviderContainer containerOf(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

/// Records every haptic the app asks for.
List<String> recordHaptics(WidgetTester tester) {
  final haptics = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') {
      haptics.add(call.arguments as String);
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return haptics;
}

/// Taylor on Join or start a group, with a profile and no group yet.
/// Returns the crew, whose reads of the group can be held.
Future<HomeCrew> pumpOnJoin(WidgetTester tester) async {
  final auth = FakeAuth.signedInAs(taylor);
  final crew = HomeCrew(caller: () => auth.current?.id);
  await pumpApp(
    tester,
    auth: auth,
    profiles: FakeProfileRepository(withProfile: [taylor.id]),
    crew: crew,
  );
  expect(find.byType(HomeScreen), findsNothing);
  return crew;
}

/// Pumps frames, no time passing, until [what] shows.
Future<void> pumpUntilShown(WidgetTester tester, Type what) async {
  for (var i = 0; i < 5 && find.byType(what).evaluate().isEmpty; i++) {
    await tester.pump();
  }
  expect(find.byType(what), findsOneWidget);
}

/// What Join or start's Create does: start The Usuals and tell the gate.
/// Returns once Home's content first shows, unless [until] names another
/// part of Home to wait for.
Future<void> startTheUsuals(
  WidgetTester tester, {
  Type until = ArrivalWelcome,
}) async {
  final container = containerOf(tester);
  final id = await container.read(crewRepositoryProvider).startGroup(usuals);
  container.read(setupGateProvider.notifier).groupEntered(id);
  await pumpUntilShown(tester, until);
}

/// The toast's motion, on its way in.
Finder get toastMotion => find.byType(ToastEntranceMotion);

/// How clear the toast is drawn now, from its own fade.
double toastOpacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.descendant(of: toastMotion, matching: find.byType(FadeTransition)),
    )
    .opacity
    .value;

/// Where the toast's words are now, down the screen.
double toastTop(WidgetTester tester) =>
    tester.getTopLeft(find.text(youreIn)).dy;

/// Home's blocks that rise or fade in: the top bar, the title, the card
/// and the steps.
List<RiseIn> blocks(WidgetTester tester) => tester
    .widgetList<RiseIn>(
      find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byType(RiseIn),
      ),
    )
    .toList();

/// The opacity and the drop [block] is drawn with now.
({double opacity, double drop}) lookOf(WidgetTester tester, int block) {
  final rise = find
      .descendant(of: find.byType(HomeScreen), matching: find.byType(RiseIn))
      .at(block);
  final opacity = tester
      .widget<Opacity>(
        find.descendant(of: rise, matching: find.byType(Opacity)).first,
      )
      .opacity;
  final drop = tester
      .widget<Transform>(
        find.descendant(of: rise, matching: find.byType(Transform)).first,
      )
      .transform
      .getTranslation()
      .y;
  return (opacity: opacity, drop: drop);
}

void main() {
  testWidgets('the first Home rises in block by block, then "You\'re in" '
      'rises on Settle, with the success haptic as it lands', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpOnJoin(tester);
    await startTheUsuals(tester);

    // Each block's turn: after the setup step's fade, a stagger apart. The
    // top bar only fades; the rest rise.
    final rising = blocks(tester);
    const fast = AppDurations.durationFast;
    const stagger = AppDurations.durationStagger;
    expect(rising.map((b) => (b.rises, b.play, startOf(b))), [
      (false, true, fast + stagger),
      (true, true, fast + stagger),
      (true, true, fast + stagger * 2),
      (true, true, fast + stagger * 3),
    ]);
    // Waiting for the setup step to fade: nothing shows yet.
    for (var i = 0; i < rising.length; i++) {
      expect(lookOf(tester, i).opacity, 0, reason: 'block $i');
    }
    expect(lookOf(tester, 1).drop, AppSpacing.space2);

    // Part way up, the title moves whole: its text is its full size.
    final titleSize = tester.getSize(onHome(strings.tabHome));
    await tester.pump(
      AppDurations.durationFast +
          AppDurations.durationStagger +
          AppDurations.durationFast ~/ 2,
    );
    final mid = lookOf(tester, 1);
    expect(mid.opacity, inExclusiveRange(0, 1));
    expect(mid.drop, inExclusiveRange(0, AppSpacing.space2));
    expect(tester.getSize(onHome(strings.tabHome)), titleSize);

    // No toast until the tab bar is up.
    final elapsed =
        AppDurations.durationFast +
        AppDurations.durationStagger +
        AppDurations.durationFast ~/ 2;
    await tester.pump(landsAfter - elapsed - const Duration(milliseconds: 1));
    expect(find.text(youreIn), findsNothing);
    expect(haptics, isEmpty);
    for (var i = 0; i < rising.length; i++) {
      expect(lookOf(tester, i), (opacity: 1.0, drop: 0.0), reason: '$i');
    }

    await tester.pump(const Duration(milliseconds: 2));
    expect(find.text(youreIn), findsOneWidget);

    // It comes in as Motion 23 draws it, not as every other toast does
    // (decision 18): up space-4 on Settle over durationBase, fading in over
    // the first durationFast. No haptic until it lands.
    expect(
      tester.widget<ToastEntranceMotion>(toastMotion).entrance,
      AppToastEntrance.settle,
    );
    expect(
      find.descendant(of: toastMotion, matching: find.byType(SlideTransition)),
      findsNothing,
    );
    const base = AppDurations.durationBase;
    await tester.pump(fast ~/ 2);
    final half = (opacity: toastOpacity(tester), top: toastTop(tester));
    expect(half.opacity, closeTo(AppEasing.easeSettle.transform(0.5), 0.01));
    await tester.pump(fast ~/ 2);
    expect(toastOpacity(tester), 1);
    final faded = toastTop(tester);
    await tester.pump(base - fast - const Duration(milliseconds: 2));
    expect(haptics, isEmpty);
    await tester.pump(const Duration(milliseconds: 2));
    expect(haptics, ['HapticFeedbackType.successNotification']);
    await tester.pump();
    final landed = toastTop(tester);
    expect(
      half.top - landed,
      closeTo(
        AppSpacing.space4 *
            (1 -
                AppEasing.easeSettle.transform(
                  (fast ~/ 2).inMicroseconds / base.inMicroseconds,
                )),
        0.1,
      ),
    );
    expect(faded - landed, inExclusiveRange(0, AppSpacing.space4));

    // Landed, above the tab bar and on screen.
    await expectReachable(tester, find.text(youreIn), tappable: false);
    expect(
      tester.getRect(find.text(youreIn)).bottom,
      lessThan(tester.getRect(find.byType(AppTabBar)).top),
    );
    expect(containerOf(tester).read(firstArrivalProvider).pending, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('it plays once: going to another tab and back is the normal '
      'tab', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpOnJoin(tester);
    await startTheUsuals(tester);
    await tester.pumpAndSettle();
    // Let the toast go.
    await tester.pump(const Duration(seconds: ToastTiming.confirmSeconds));
    await tester.pumpAndSettle();
    expect(find.text(youreIn), findsNothing);
    expect(haptics, hasLength(1));

    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pump();
    for (var i = 0; i < blocks(tester).length; i++) {
      expect(lookOf(tester, i), (opacity: 1.0, drop: 0.0), reason: '$i');
    }
    await tester.pumpAndSettle();
    expect(find.text(youreIn), findsNothing);
    expect(haptics, hasLength(1));
  });

  testWidgets('someone already in a group opens on the normal Home: nothing '
      'rises and no toast', (tester) async {
    final haptics = recordHaptics(tester);
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam), settle: false);
    await tester.pump();
    await tester.pump();
    for (final block in blocks(tester)) {
      expect(block.play, isFalse);
    }
    await tester.pumpAndSettle();
    await tester.pump(landsAfter * 2);
    expect(find.text(strings.homeNewYoureIn(usuals)), findsNothing);
    expect(haptics, isEmpty);
  });

  testWidgets('with Reduce Motion, Home comes in as one piece and the toast '
      'still shows, fading in', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final haptics = recordHaptics(tester);
    await pumpOnJoin(tester);
    await startTheUsuals(tester);

    // Every block is in place from the first frame: nothing moves.
    for (var i = 0; i < blocks(tester).length; i++) {
      expect(lookOf(tester, i), (opacity: 1.0, drop: 0.0), reason: '$i');
    }

    // The toast waits for Home's crossfade, then fades in without moving,
    // and the haptic comes once it is in.
    final fade = MotionPlan.fade.duration;
    await tester.pump(fade - const Duration(milliseconds: 1));
    expect(find.text(youreIn), findsNothing);
    await tester.pump(const Duration(milliseconds: 2));
    expect(find.text(youreIn), findsOneWidget);
    expect(
      find.ancestor(
        of: find.text(youreIn),
        matching: find.byType(SlideTransition),
      ),
      findsNothing,
    );
    expect(toastMotion, findsNothing);
    await tester.pump(fade - const Duration(milliseconds: 2));
    expect(haptics, isEmpty);
    await tester.pump(const Duration(milliseconds: 2));
    expect(haptics, ['HapticFeedbackType.successNotification']);
    await tester.pumpAndSettle();
  });

  testWidgets('a slow first read: the skeleton gives way to the card rising '
      'at once, the steps a stagger after, then the toast', (tester) async {
    final haptics = recordHaptics(tester);
    final crew = await pumpOnJoin(tester);
    crew.groupHold = Completer<void>();
    await startTheUsuals(tester, until: HomeSkeleton);

    // The read is slow: the skeleton shows after the quiet wait, while the
    // title rises and the tab bar slides up.
    await tester.pump(LoadingTiming.quietFor + AppDurations.durationBase);
    final quiet = find.descendant(
      of: find.byType(HomeSkeleton),
      matching: find.byType(Visibility),
    );
    expect(tester.widget<Visibility>(quiet.first).visible, isTrue);
    expect(find.text(youreIn), findsNothing);

    // When it lands nothing waits again where the skeleton was.
    crew.groupHold!.complete();
    await pumpUntilShown(tester, ArrivalWelcome);
    const fast = AppDurations.durationFast;
    const stagger = AppDurations.durationStagger;
    final content = blocks(tester).skip(2).toList();
    expect(content.map((b) => (b.play, startOf(b))), [
      (true, Duration.zero),
      (true, stagger),
    ]);
    await tester.pump(fast ~/ 2);
    expect(lookOf(tester, 2).opacity, inExclusiveRange(0, 1));

    // The tab bar is long up, so the toast comes once the steps are in.
    final stepsIn = stagger + fast;
    await tester.pump(stepsIn - fast ~/ 2 - const Duration(milliseconds: 1));
    expect(find.text(youreIn), findsNothing);
    await tester.pump(const Duration(milliseconds: 2));
    for (var i = 2; i < 4; i++) {
      expect(lookOf(tester, i), (opacity: 1.0, drop: 0.0), reason: '$i');
    }
    expect(find.text(youreIn), findsOneWidget);
    expect(haptics, isEmpty);
    await tester.pump(AppDurations.durationBase);
    expect(haptics, ['HapticFeedbackType.successNotification']);
    expect(containerOf(tester).read(firstArrivalProvider).pending, isFalse);
    await tester.pumpAndSettle();
  });
}
