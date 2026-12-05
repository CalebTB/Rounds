// Make a new code on Invite to group (MvpCrewInviteNew; Sprint 8: "Make a
// new code on Invite asks first, then the old code stops working"; Done
// when: "After Make a new code, the old code is refused"). From Sprint 13
// it reads "Make a new link"; the new QR and link are in
// invite_link_test.dart.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/invite_new_code_button.dart';
import 'package:rounds/features/crew/invite_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import 'crew_test_kit.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];

/// [finder] on Invite to group only.
Finder onInvite(Finder finder) =>
    find.descendant(of: find.byType(InviteScreen), matching: finder);

/// The sheet's button labelled [label].
Finder sheetButton(String label) => find.widgetWithText(AppButton, label).first;

/// Sam and Jordan in "The Usuals"; [caller] says who is calling the
/// server, Sam unless a test makes it someone else.
({FakeAuth auth, FakeCrewRepository crew, String groupId, List<String> caller})
twoFriends() {
  final auth = FakeAuth.signedInAs(sam);
  final caller = [sam.id];
  final crew = FakeCrewRepository(caller: () => caller.last);
  final groupId = crew.addGroup(
    name: 'The Usuals',
    members: [sam.id, jordan.id],
  );
  return (auth: auth, crew: crew, groupId: groupId, caller: caller);
}

/// Lets [message]'s toast in and checks it, then settles: a confirm
/// toast leaves on its own while the test settles.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

/// Opens Invite to group and taps Make a new code.
Future<void> tapNewCode(WidgetTester tester) async {
  await openInvite(tester);
  final link = onInvite(find.byType(InviteNewCodeButton));
  await tester.ensureVisible(link);
  await tester.pumpAndSettle();
  await tester.tap(link);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Make a new link sits under the day the code stops working, '
      'and says "link" now the link is here (Sprint 13)', (tester) async {
    await pumpApp(tester, auth: FakeAuth.signedInAs(sam));
    await openInvite(tester);

    final link = onInvite(find.text(strings.inviteNewCode));
    expect(link, findsOneWidget);
    expect(strings.inviteNewCode, 'Make a new link');
    expect(strings.inviteNewCodeTitle, 'Make a new link?');
    expect(
      tester.getTopLeft(link).dy,
      greaterThan(
        tester.getBottomLeft(onInvite(find.text('Works until Sat, Dec 5.'))).dy,
      ),
    );
  });

  testWidgets('it asks first; Cancel keeps the code as it is', (tester) async {
    final world = twoFriends();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await tapNewCode(tester);

    expect(find.text(strings.inviteNewCodeTitle), findsOneWidget);
    expect(find.text(strings.inviteNewCodeMessage), findsOneWidget);
    expect(
      tester.widget<AppButton>(sheetButton(strings.inviteNewCodeConfirm)).tone,
      AppButtonTone.primary,
    );
    expect(world.crew.invitesReplaced, isEmpty, reason: 'it asks first');

    await tester.tap(sheetButton(strings.inviteNewCodeCancel));
    await tester.pumpAndSettle();
    expect(find.text(strings.inviteNewCodeTitle), findsNothing);
    expect(world.crew.invitesReplaced, isEmpty);
    expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
  });

  testWidgets('Make a new code shows the new code and says the old one no '
      'longer works; the old code is refused and the new one joins', (
    tester,
  ) async {
    final world = twoFriends();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await tapNewCode(tester);

    await tester.tap(sheetButton(strings.inviteNewCodeConfirm));
    await seeToast(tester, strings.inviteNewCodeMade);
    expect(world.crew.invitesReplaced, [world.groupId]);
    expect(onInvite(find.text('K7Q2XM')), findsNothing);
    expect(onInvite(find.text('P3R8TN')), findsOneWidget);

    // Alex, on another phone, with the old code, then the new one.
    world.caller.add(alex.id);
    await expectLater(
      world.crew.joinGroup('K7Q2XM'),
      throwsA(
        isA<CrewFailure>().having(
          (failure) => failure.problem,
          'problem',
          CrewProblem.codeExpired,
        ),
      ),
    );
    expect(await world.crew.joinGroup('P3R8TN'), world.groupId);
  });

  testWidgets('opened again, Invite shows the new code', (tester) async {
    final world = twoFriends();
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await tapNewCode(tester);
    await tester.tap(sheetButton(strings.inviteNewCodeConfirm));
    await tester.pumpAndSettle();

    await tester.tap(topBarText(strings.tabCrew));
    await tester.pumpAndSettle();
    await openInvite(tester);
    expect(onInvite(find.text('P3R8TN')), findsOneWidget);
  });

  testWidgets('when it can\'t be made, a problem toast says so and the old '
      'code stays; Retry makes it without asking again', (tester) async {
    final world = twoFriends();
    world.crew.replaceInviteFailure = const CrewFailure(
      CrewProblem.unreachable,
    );
    await pumpApp(tester, auth: world.auth, crew: world.crew);
    await tapNewCode(tester);
    await tester.tap(sheetButton(strings.inviteNewCodeConfirm));
    await tester.pumpAndSettle();

    expect(find.text(strings.inviteNewCodeFailed), findsOneWidget);
    expect(onInvite(find.text('K7Q2XM')), findsOneWidget);
    expect(find.text(strings.inviteNewCodeMade), findsNothing);

    world.crew.replaceInviteFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await seeToast(tester, strings.inviteNewCodeMade);
    expect(find.text(strings.inviteNewCodeTitle), findsNothing);
    expect(world.crew.invitesReplaced, [world.groupId, world.groupId]);
    expect(onInvite(find.text('P3R8TN')), findsOneWidget);
  });
}
