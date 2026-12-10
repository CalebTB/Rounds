// Join or start a group through the real router, on fakes: the three
// boards (MvpGroup, MvpGroupBadCode, MvpGroupNew), the button following
// what is typed, each refusal under its field, the server out of reach,
// the button's loading state, the group name limit, the back arrow
// (decision 17), and leaving for Home as a fade (Motion 23).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/app_shell.dart';
import 'package:rounds/core/navigation/tab_bar_arrival.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/motion/push_transition.dart';
import 'package:rounds/core/widgets/text_field/field_box.dart';
import 'package:rounds/core/widgets/toast/toast_view.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_limits_repository.dart';
import 'join_or_start_test_world.dart';

/// How far the code field's box is shaken sideways.
double shakeOf(WidgetTester tester) => tester
    .widget<Transform>(
      find
          .descendant(
            of: find.descendant(
              of: codeField,
              matching: find.byType(FieldFeedback),
            ),
            matching: find.byType(Transform),
          )
          .first,
    )
    .transform
    .getTranslation()
    .x;

bool ringIsDanger(WidgetTester tester, Finder field) => tester
    .widget<FieldBox>(
      find.descendant(of: field, matching: find.byType(FieldBox)),
    )
    .hasError;

/// Taps the main button and lets the try and any motion finish.
Future<void> tapMain(WidgetTester tester) async {
  await tester.tap(mainButton);
  await tester.pumpAndSettle();
}

void main() {
  group('MvpGroup: nothing typed', () {
    testWidgets('the heading, both cards and a disabled Continue; no QR '
        'button, and the approved note', (tester) async {
      final semantics = tester.ensureSemantics();
      await openJoin(tester);

      expect(find.text(strings.joinTitle), findsOneWidget);
      expect(find.text(strings.joinNote), findsOneWidget);
      expect(find.text(strings.joinCardTitle), findsOneWidget);
      expect(find.text(strings.joinCardNote), findsOneWidget);
      expect(find.text(strings.joinStartTitle), findsOneWidget);
      expect(find.text(strings.joinStartNote), findsOneWidget);
      expect(find.byType(AppTextField), findsNWidgets(2));
      expect(find.bySemanticsLabel(strings.joinCodeLabel), findsOneWidget);
      expect(find.bySemanticsLabel(strings.joinGroupNameLabel), findsOneWidget);
      expect(
        find.bySemanticsLabel(strings.stepDotsLabel(3, 3)),
        findsOneWidget,
      );
      expect(find.byType(AppTabBar), findsNothing);

      // The QR button and the invite link wait ("Not yet").
      expect(find.byType(AppIconButton), findsNothing);

      expect(buttonOf(tester).label, strings.joinContinue);
      expect(buttonOf(tester).onPressed, isNull);
      semantics.dispose();
    });

    testWidgets('on a cold start there is no back arrow, and the phone\'s '
        'own back leaves the app (decision 17)', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openJoin(tester);
      expect(find.byType(TopBarBackArrow), findsNothing);

      expect(await tester.binding.handlePopRoute(), isFalse);
      await tester.pumpAndSettle();
      expect(calls, contains('SystemNavigator.pop'));
      expect(find.byType(JoinOrStartScreen), findsOneWidget);
    });

    testWidgets('over Pay links and Your profile the back arrow shows and '
        'returns to Pay links (Sprint 10)', (tester) async {
      final semantics = tester.ensureSemantics();
      await openJoin(tester);
      GoRouter.of(
        tester.element(find.byType(JoinOrStartScreen)),
      ).go(AppRoutes.joinAfterProfile);
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(strings.topBarBack(strings.payLinksName)),
        findsOneWidget,
      );
      await tester.tap(find.byType(TopBarBackArrow));
      await tester.pumpAndSettle();
      expect(find.byType(PayLinksScreen), findsOneWidget);
      expect(find.byType(JoinOrStartScreen), findsNothing);
      await tester.tap(find.byType(TopBarBackArrow));
      await tester.pumpAndSettle();
      expect(find.byType(YourProfileScreen), findsOneWidget);
      expect(find.byType(PayLinksScreen), findsNothing);
      semantics.dispose();
    });
  });

  group('the button follows what is typed', () {
    testWidgets('a code reads "Join group", a name "Create {name}", and with '
        'both the field edited last wins', (tester) async {
      await openJoin(tester);

      await typeInto(tester, codeField, liveCode);
      expect(buttonOf(tester).label, strings.joinJoinGroup);
      expect(buttonOf(tester).onPressed, isNotNull);

      await typeInto(tester, groupNameField, 'The Usuals');
      expect(buttonOf(tester).label, strings.joinCreateGroup('The Usuals'));

      await typeInto(tester, codeField, 'K7Q2X');
      expect(buttonOf(tester).label, strings.joinJoinGroup);

      await typeInto(tester, codeField, '');
      expect(buttonOf(tester).label, strings.joinCreateGroup('The Usuals'));

      await typeInto(tester, groupNameField, '   ');
      expect(buttonOf(tester).label, strings.joinContinue);
      expect(buttonOf(tester).onPressed, isNull);
    });
  });

  group('joining', () {
    testWidgets('a code in any case, with spaces or hyphens, joins; leaving '
        'is a fade, not a push, and arms the first arrival', (tester) async {
      final world = await openJoin(tester);
      await typeInto(tester, codeField, 'k7q-2x m');
      await tester.tap(mainButton);
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);

      expect(world.crew.joinedWith, ['k7q-2x m']);
      expect(world.crew.groupOf(taylor.id), world.samsGroup);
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
      expect(
        tester.widget<TabBarArrival>(find.byType(TabBarArrival)).arriving,
        isTrue,
      );
      // Join keeps showing that it is working while it fades away.
      expect(buttonOf(tester).loading, isTrue);

      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(JoinOrStartScreen, skipOffstage: false), findsNothing);
      expect(
        GoRouter.of(tester.element(find.byType(HomeScreen))).canPop(),
        isFalse,
      );
    });

    testWidgets('MvpGroupBadCode: a mistyped code says so under the field in '
        'danger, and shakes once each try', (tester) async {
      await openJoin(tester);
      await typeInto(tester, codeField, '7Q2X');
      await tester.tap(mainButton);
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 4);
      expect(shakeOf(tester), isNot(0));
      await tester.pumpAndSettle();

      expect(under(codeField, strings.joinCodeNotFound), findsOneWidget);
      expect(ringIsDanger(tester, codeField), isTrue);
      expect(shakeOf(tester), 0);
      expect(buttonOf(tester).label, strings.joinJoinGroup);
      expect(textIn(tester, codeField), '7Q2X');

      // The same code again shakes again.
      await tester.tap(mainButton);
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 4);
      expect(shakeOf(tester), isNot(0));
      await tester.pumpAndSettle();

      // Editing the code clears it at once.
      await typeInto(tester, codeField, '7Q2XM');
      await tester.pumpAndSettle();
      expect(find.text(strings.joinCodeNotFound), findsNothing);
      expect(ringIsDanger(tester, codeField), isFalse);
    });

    testWidgets('an expired code gets the approved line', (tester) async {
      await openJoin(tester);
      await typeInto(tester, codeField, expiredCode.toLowerCase());
      await tapMain(tester);

      expect(under(codeField, strings.joinCodeExpired), findsOneWidget);
    });

    testWidgets('already in a group (RD003, gone since Sprint 16), with no '
        'group on a second look, gets no line of its own: the toast says the '
        'join didn\'t go through', (tester) async {
      final world = await openJoin(tester);
      world.crew.joinFailure = const CrewFailure(CrewProblem.alreadyInGroup);
      await typeInto(tester, codeField, liveCode);
      await tapMain(tester);

      expect(find.text(strings.joinAlreadyInGroup), findsNothing);
      expect(find.text(strings.joinJoinFailed), findsOneWidget);
      expect(find.byType(JoinOrStartScreen), findsOneWidget);
    });

    testWidgets('no profile gets its own line', (tester) async {
      final world = await openJoin(tester);
      world.crew.joinFailure = const CrewFailure(CrewProblem.noProfile);
      await typeInto(tester, codeField, liveCode);
      await tapMain(tester);

      expect(under(codeField, strings.joinNoProfile), findsOneWidget);
    });

    testWidgets('too many wrong codes gets its own line, in the same danger '
        'look, and the code stays to fix', (tester) async {
      final world = await openJoin(tester);
      world.crew.joinFailure = const CrewFailure(CrewProblem.tooManyCodeTries);
      await typeInto(tester, codeField, liveCode);
      await tapMain(tester);

      expect(under(codeField, strings.joinCodeTooManyTries), findsOneWidget);
      expect(ringIsDanger(tester, codeField), isTrue);
      expect(textIn(tester, codeField), liveCode);
      expect(world.crew.groupOf(taylor.id), isNull);
    });

    testWidgets('out of reach: a toast says so, the code stays, and Retry '
        'joins', (tester) async {
      final world = await openJoin(tester);
      world.crew.joinFailure = const CrewFailure(CrewProblem.unreachable);
      await typeInto(tester, codeField, liveCode);
      await tapMain(tester);

      expect(find.text(strings.joinJoinFailed), findsOneWidget);
      expect(find.text(strings.joinCodeNotFound), findsNothing);
      expect(textIn(tester, codeField), liveCode);
      expect(buttonOf(tester).loading, isFalse);
      expect(buttonOf(tester).label, strings.joinJoinGroup);
      // The toast floats above the button, not over it, as on Your
      // profile: the two setup steps place it the same way.
      final toast = tester.getRect(find.byType(AppToastView));
      expect(toast.bottom, lessThan(tester.getRect(mainButton).top));
      expect(mainButton.hitTestable(), findsOneWidget);

      world.crew.joinFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(world.crew.joinedWith, [liveCode, liveCode]);
    });

    testWidgets('editing either field sends the toast away, showing the '
        'button again', (tester) async {
      final world = await openJoin(tester);
      world.crew.joinFailure = const CrewFailure(CrewProblem.unreachable);
      await typeInto(tester, codeField, liveCode);
      await tapMain(tester);
      expect(find.byType(AppToastView), findsOneWidget);

      await typeInto(tester, codeField, 'K7Q2X');
      await tester.pumpAndSettle();
      expect(find.byType(AppToastView), findsNothing);
      expect(mainButton.hitTestable(), findsOneWidget);

      await tapMain(tester);
      expect(find.byType(AppToastView), findsOneWidget);
      await typeInto(tester, groupNameField, 'The Usuals');
      await tester.pumpAndSettle();
      expect(find.byType(AppToastView), findsNothing);
    });

    testWidgets('a try that hangs gives up after LoadingTiming.giveUpAfter '
        'and says so', (tester) async {
      final world = await openJoin(tester);
      world.crew.hold = Completer();
      await typeInto(tester, codeField, liveCode);
      await tester.tap(mainButton);
      await tester.pump();
      expect(buttonOf(tester).loading, isTrue);

      await tester.pump(LoadingTiming.giveUpAfter);
      await tester.pumpAndSettle();
      expect(buttonOf(tester).loading, isFalse);
      expect(find.text(strings.joinJoinFailed), findsOneWidget);
      world.crew.hold!.complete();
    });

    testWidgets('while it waits, the button shows "Joining" with the loader '
        'and ignores taps', (tester) async {
      final world = await openJoin(tester);
      world.crew.hold = Completer();
      await typeInto(tester, codeField, liveCode);
      await tester.tap(mainButton);
      await tester.pump();

      expect(buttonOf(tester).loading, isTrue);
      expect(buttonOf(tester).loadingLabel, strings.joinJoining);
      expect(
        find.descendant(of: mainButton, matching: find.byType(CirclesLoader)),
        findsOneWidget,
      );
      await tester.tap(mainButton);
      await tester.pump();
      expect(world.crew.joinedWith, [liveCode]);

      world.crew.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  group('starting', () {
    testWidgets('MvpGroupNew: "Create The Usuals" starts it and fades to '
        'Home', (tester) async {
      final world = await openJoin(tester);
      await typeInto(tester, groupNameField, ' The Usuals ');
      expect(buttonOf(tester).label, strings.joinCreateGroup('The Usuals'));
      await tapMain(tester);

      expect(world.crew.started, ['The Usuals']);
      expect(world.crew.groupOf(taylor.id), isNot(world.samsGroup));
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('while it waits, the button reads "Creating The Usuals"', (
      tester,
    ) async {
      final world = await openJoin(tester);
      world.crew.hold = Completer();
      await typeInto(tester, groupNameField, 'The Usuals');
      await tester.tap(mainButton);
      await tester.pump();

      expect(buttonOf(tester).loading, isTrue);
      expect(buttonOf(tester).loadingLabel, strings.joinCreating('The Usuals'));
      world.crew.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
    });

    testWidgets('the group name stops at the group_name limit from '
        'app_config', (tester) async {
      await openJoin(
        tester,
        limits: FakeLimitsRepository(
          limits: const NameLimits(firstName: 40, groupName: 12, circleName: 40),
        ),
      );
      await typeInto(tester, groupNameField, 'The Usuals and friends');
      expect(textIn(tester, groupNameField), 'The Usuals a');
    });

    testWidgets('a name typed past the limit before it loaded says so, and '
        'nothing is sent', (tester) async {
      final limits = FakeLimitsRepository()..hold = Completer();
      final world = await openJoin(tester, limits: limits);
      await typeInto(tester, groupNameField, 'A' * 45);
      limits.hold!.complete();
      await tester.pumpAndSettle();
      await tapMain(tester);

      expect(under(groupNameField, strings.joinGroupNameTooLong(40)), findsOne);
      expect(ringIsDanger(tester, groupNameField), isTrue);
      expect(world.crew.started, isEmpty);
    });

    // Already in a group (RD003) is gone since Sprint 16: no line of its own.
    final refusals = {
      CrewProblem.noProfile: strings.joinNoProfile,
      CrewProblem.nameRefused: strings.joinGroupNameRefused,
    };
    for (final MapEntry(key: problem, value: line) in refusals.entries) {
      testWidgets('${problem.name} says so under the group name', (
        tester,
      ) async {
        final world = await openJoin(tester);
        world.crew.startFailure = CrewFailure(problem);
        await typeInto(tester, groupNameField, 'The Usuals');
        await tapMain(tester);

        expect(under(groupNameField, line), findsOneWidget);
        expect(find.text(strings.joinCodeNotFound), findsNothing);

        await typeInto(tester, groupNameField, 'The Usual');
        await tester.pumpAndSettle();
        expect(find.text(line), findsNothing);
      });
    }

    testWidgets('out of reach: a toast names the group, and the name stays', (
      tester,
    ) async {
      final world = await openJoin(tester);
      world.crew.startFailure = const CrewFailure(CrewProblem.unreachable);
      await typeInto(tester, groupNameField, 'The Usuals');
      await tapMain(tester);

      expect(find.text(strings.joinStartFailed('The Usuals')), findsOneWidget);
      expect(textIn(tester, groupNameField), 'The Usuals');
      expect(world.crew.groupOf(taylor.id), isNull);
    });
  });

  group('with Reduce Motion on', () {
    testWidgets('a mistyped code doesn\'t shake; its line only fades in', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openJoin(tester);
      await typeInto(tester, codeField, '7Q2X');
      await tester.tap(mainButton);
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.pump(AppDurations.durationBase ~/ 8);
        expect(shakeOf(tester), 0);
      }
      await tester.pumpAndSettle();
      expect(under(codeField, strings.joinCodeNotFound), findsOneWidget);
    });
  });
}
