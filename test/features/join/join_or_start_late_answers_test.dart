// Join or start a group when the answer doesn't match what the screen
// expects, through the real router on fakes: a start the server finished
// after the app gave up on it, a profile the server no longer has, a field
// edited while its try waits, and Join fading out over Your profile with
// its back arrow in place (Motion 23).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/tab_bar_arrival.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_box.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back_arrow.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../support/app_harness.dart';
import 'join_or_start_test_world.dart';

bool ringIsDanger(WidgetTester tester, Finder field) => tester
    .widget<FieldBox>(
      find.descendant(of: field, matching: find.byType(FieldBox)),
    )
    .hasError;

/// Taps the main button, then waits out [LoadingTiming.giveUpAfter].
Future<void> tapAndGiveUp(WidgetTester tester) async {
  await tester.tap(mainButton);
  await tester.pump();
  await tester.pump(LoadingTiming.giveUpAfter);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a start the server finished after the app gave up: Retry '
      'finds their group and goes on to Home as the first arrival', (
    tester,
  ) async {
    final world = await openJoin(tester);
    world.crew.hold = Completer();
    await typeInto(tester, groupNameField, 'The Usuals');
    await tapAndGiveUp(tester);
    expect(find.text(strings.joinStartFailed('The Usuals')), findsOneWidget);

    // The server finishes the start after all.
    world.crew.hold!.complete();
    await tester.pumpAndSettle();
    expect(world.crew.groupOf(taylor.id), isNotNull);
    expect(find.byType(JoinOrStartScreen), findsOneWidget);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(
      under(groupNameField, strings.joinStartAlreadyInGroup),
      findsNothing,
    );
    expect(
      tester.widget<TabBarArrival>(find.byType(TabBarArrival)).arriving,
      isTrue,
    );

    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(world.crew.started, ['The Usuals', 'The Usuals']);
  });

  testWidgets('a join the server finished after the app gave up: Retry '
      'goes on to Home', (tester) async {
    final world = await openJoin(tester);
    world.crew.hold = Completer();
    await typeInto(tester, codeField, liveCode);
    await tapAndGiveUp(tester);
    expect(find.text(strings.joinJoinFailed), findsOneWidget);

    world.crew.hold!.complete();
    await tester.pumpAndSettle();
    expect(world.crew.groupOf(taylor.id), world.samsGroup);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('no profile on the server: the gate looks again and Your '
      'profile opens, since a cold start\'s Join has no back arrow '
      '(decision 17)', (tester) async {
    final world = await openJoin(tester);
    expect(find.byType(TopBarBackArrow), findsNothing);
    world.profiles.forget(taylor.id);
    await typeInto(tester, codeField, liveCode);
    await tester.tap(mainButton);
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(under(codeField, strings.joinNoProfile), findsNothing);

    await tester.pumpAndSettle();
    expect(find.byType(YourProfileScreen), findsOneWidget);
    expect(find.byType(JoinOrStartScreen), findsNothing);
    expect(world.crew.groupOf(taylor.id), isNull);
  });

  testWidgets('a code edited while its join waits doesn\'t get the old '
      'code\'s error', (tester) async {
    final world = await openJoin(tester);
    world.crew.hold = Completer();
    await typeInto(tester, codeField, '7Q2X');
    await tester.tap(mainButton);
    await tester.pump();
    await typeInto(tester, codeField, '7Q2XM');

    world.crew.hold!.complete();
    await tester.pumpAndSettle();

    expect(find.text(strings.joinCodeNotFound), findsNothing);
    expect(ringIsDanger(tester, codeField), isFalse);
    expect(buttonOf(tester).loading, isFalse);
    expect(buttonOf(tester).label, strings.joinJoinGroup);
    expect(textIn(tester, codeField), '7Q2XM');
  });

  testWidgets('a name edited while its start waits: the toast names the try '
      'that was sent, and its Retry sends that one', (tester) async {
    final world = await openJoin(tester);
    world.crew
      ..hold = Completer()
      ..startFailure = const CrewFailure(CrewProblem.unreachable);
    await typeInto(tester, groupNameField, 'The Usuals');
    await tester.tap(mainButton);
    await tester.pump();
    await typeInto(tester, groupNameField, 'Book club');

    world.crew.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text(strings.joinStartFailed('The Usuals')), findsOneWidget);

    world.crew.startFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.crew.started, ['The Usuals', 'The Usuals']);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('over Your profile, the back arrow stays while Join fades out, '
      'as the keyboard goes down (Motion 23)', (tester) async {
    await openJoin(tester);
    GoRouter.of(
      tester.element(find.byType(JoinOrStartScreen)),
    ).go(AppRoutes.joinAfterProfile);
    await tester.pumpAndSettle();
    final arrowOnJoin = find.descendant(
      of: find.byType(JoinOrStartScreen),
      matching: find.byType(TopBarBackArrow),
    );
    expect(arrowOnJoin, findsOneWidget);

    // The keyboard is up while the code is typed, and goes down as the
    // focus moves to Home.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await typeInto(tester, codeField, liveCode);
    await tester.tap(mainButton);
    await tester.pump();
    tester.view.resetViewInsets();
    await tester.pump(AppDurations.durationFast ~/ 2);

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(arrowOnJoin, findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(JoinOrStartScreen), findsNothing);
  });
}
