// Home for a new group holds on the smallest and the largest phone, at the
// default and the largest text size: every line and button can be seen and
// reached, nothing is cut short, in each state and with long content.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/home/home_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'home_support.dart';

/// A group name as long as the server takes: 40 characters.
const longGroupName = 'The Saturday Morning Pancake Supper Club';

/// The test people with names as long as the server takes.
final Map<String, FakePerson> longNames = {
  for (var i = 0; i < testPeople.length; i++)
    testPeople[i].id: (
      firstName:
          '${testPeople[i].firstName} Maximiliana Josephine Alexandrina Rose'
              .substring(0, 40),
      birthMonth: i + 1,
      birthDay: 10 + i,
    ),
};

Future<void> expectAllReachable(
  WidgetTester tester,
  List<String> lines,
  List<String> buttons,
) async {
  expect(tester.takeException(), isNull);
  await expectReachable(tester, find.byType(BrandLockup), tappable: false);
  for (final line in lines) {
    await expectReachable(tester, onHome(line), tappable: false);
  }
  for (final label in buttons) {
    await expectReachable(tester, buttonNamed(label), whole: true);
  }
  expectNoBrokenWords(tester);
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(loadRoboto);

  test('the long names are as long as the server takes', () {
    expect(longGroupName.runes.length, 40);
    for (final person in longNames.values) {
      expect(person.firstName.runes.length, 40);
    }
  });

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('just you: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final world = groupOf(auth, [sam]);
        await pumpApp(
          tester,
          auth: auth,
          crew: world.crew,
          phone: phone,
          textScale: scale,
        );
        await expectAllReachable(
          tester,
          [
            strings.tabHome,
            strings.homeNewYourGroup.toUpperCase(),
            usuals,
            strings.homeNewJustYou,
            strings.homeNewGetStarted,
            strings.homeNewInviteTitle,
            strings.homeNewInviteNote,
            strings.homeNewEventTitle,
            strings.homeNewEventNote,
            strings.homeNewFootnoteSolo,
          ],
          [strings.homeNewInvite, strings.homeNewStart],
        );
      });

      testWidgets('friends in, with long names: nothing is clipped $where', (
        tester,
      ) async {
        final auth = FakeAuth.signedInAs(sam);
        final world = groupOf(
          auth,
          testPeople,
          name: longGroupName,
          people: longNames,
        );
        await pumpApp(
          tester,
          auth: auth,
          crew: world.crew,
          phone: phone,
          textScale: scale,
        );
        final names = [for (final p in testPeople.skip(1)) longNames[p.id]!];
        await expectAllReachable(
          tester,
          [
            longGroupName,
            strings.homeNewFriendsJoined(6),
            strings.homeNewJoinedMore(
              names[0].firstName,
              names[1].firstName,
              names[2].firstName,
              3,
            ),
            strings.homeNewFootnoteJoined,
          ],
          [strings.homeNewInviteMore, strings.homeNewStart],
        );
      });

      testWidgets('couldn\'t load: nothing is clipped $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final world = groupOf(auth, [sam]);
        world.crew.groupError = const CrewFailure(CrewProblem.unreachable);
        await pumpApp(
          tester,
          auth: auth,
          crew: world.crew,
          phone: phone,
          textScale: scale,
        );
        await expectAllReachable(
          tester,
          [
            strings.tabHome,
            strings.homeLoadFailedTitle,
            strings.homeLoadFailedMessage,
          ],
          [strings.errorStateTryAgain],
        );
      });

      testWidgets('loading: the skeleton fits $where', (tester) async {
        final auth = FakeAuth.signedInAs(sam);
        final world = groupOf(auth, [sam]);
        world.crew.groupHold = Completer<void>();
        await pumpApp(
          tester,
          auth: auth,
          crew: world.crew,
          phone: phone,
          textScale: scale,
          settle: false,
        );
        await tester.pump(LoadingTiming.quietFor);
        expect(find.byType(HomeSkeleton), findsOneWidget);
        expect(tester.takeException(), isNull);
        final screen = tester.getRect(find.byType(HomeScreen));
        final skeleton = tester.getRect(find.byType(HomeSkeleton));
        expect(skeleton.left, greaterThanOrEqualTo(screen.left));
        expect(skeleton.right, lessThanOrEqualTo(screen.right));
        expectNoBrokenWords(tester);
        world.crew.groupHold!.complete();
        await tester.pumpAndSettle();
      });
    }
  }
}
