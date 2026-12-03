// Done when: "A brand-new test person is walked through Your profile, then
// Join or start a group, and lands on Home." Since Sprint 10 Pay links is
// the step between them, and Taylor skips it.
//
// The whole walk on the real screens through the real router, typed and
// tapped as a friend would, on fake repositories. Taylor, with no profile
// and no group, fills in Your profile, skips Pay links, then joins Sam's
// group with the code
// he sent, or starts one of her own, and lands on Home. It runs on an
// everyday phone, and on the smallest and the largest phone at about 3.1x
// text, iPhone's largest size (decision 28), with text measured in
// Roboto, Android's own font.
//
// Each step's own details are in its screen's tests
// (test/features/profile/, test/features/join/, test/features/home/), the
// gate's moves in test/core/navigation/setup_flow_test.dart, and the same
// requests against the real server in test/local_stack/.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/join/join_or_start_screen.dart';
import 'package:rounds/features/pay_links/pay_links_screen.dart';
import 'package:rounds/features/profile/profile_draft.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';

import '../../features/crew/crew_test_kit.dart' as crew;
import '../../features/join/join_or_start_test_world.dart' as join;
import '../../features/profile/profile_screen_support.dart' as profile;
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/real_font.dart';

final taylor = testPeople[6];
final sam = testPeople[0];

/// The code Sam sent, good for a week.
const samsCode = 'K7Q2XM';

/// Taylor, brand new: no profile and no group. Sam has a profile and The
/// Usuals, with a live code.
({
  FakeAuth auth,
  FakeProfileRepository profiles,
  FakeCrewRepository crew,
  String samsGroup,
})
brandNewTaylor() {
  final auth = FakeAuth.signedInAs(taylor);
  final profiles = FakeProfileRepository(withProfile: [sam.id]);
  final crew = FakeCrewRepository(
    caller: () => auth.current?.id,
    profiles: profiles,
  );
  final samsGroup = crew.addGroup(name: 'The Usuals', members: [sam.id]);
  crew.addInvite(
    samsGroup,
    samsCode,
    expiresAt: testToday.add(const Duration(days: 7)),
  );
  return (auth: auth, profiles: profiles, crew: crew, samsGroup: samsGroup);
}

/// Scrolls [finder] into view and taps it, as a thumb would.
Future<void> tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Types [text] into [field] once it is scrolled into view.
Future<void> typeShown(WidgetTester tester, Finder field, String text) async {
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

/// Your profile, as Taylor fills it in: her name, March 9, no year. Then
/// Continue.
Future<void> fillInYourProfile(WidgetTester tester) async {
  expect(find.byType(YourProfileScreen), findsOneWidget);
  expect(find.byType(AppTabBar), findsNothing);
  expect(find.bySemanticsLabel(strings.stepDotsLabel(1, 3)), findsOneWidget);

  await typeShown(tester, profile.nameField, 'Taylor');
  await profile.pickMonth(tester, 'March');
  await typeShown(tester, profile.dayField, '9');
  await tapShown(tester, profile.continueButton);
}

/// Pay links, step 2 of 3, as Taylor skips it.
Future<void> skipPayLinks(WidgetTester tester) async {
  expect(find.byType(PayLinksScreen), findsOneWidget);
  expect(find.byType(AppTabBar), findsNothing);
  expect(find.bySemanticsLabel(strings.stepDotsLabel(2, 3)), findsOneWidget);
  await tapShown(tester, find.text(strings.payLinksSkip));
}

/// Taps Join or start's main button, then watches Home arrive: "You're in
/// The Usuals" has to show on the way (Motion 23). The toast waits for
/// Home's blocks and the tab bar (ArrivalSchedule), then rests for its
/// lifetime and leaves, so it is looked for frame by frame rather than
/// after everything settles. It lands well within two seconds.
Future<void> enterAndWatchForYoureIn(WidgetTester tester) async {
  await tester.ensureVisible(join.mainButton);
  await tester.pumpAndSettle();
  await tester.tap(join.mainButton);
  final youreIn = find.text(strings.homeNewYoureIn('The Usuals'));
  for (var frame = 0; frame < 40 && youreIn.evaluate().isEmpty; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(youreIn, findsOneWidget);
  await tester.pumpAndSettle();
}

/// On Home, with the tabs, the group's name, and nothing of setup left to
/// go back to.
void expectOnHome(WidgetTester tester) {
  expect(find.byType(HomeScreen), findsOneWidget);
  expect(find.byType(AppTabBar), findsOneWidget);
  expect(find.byType(YourProfileScreen, skipOffstage: false), findsNothing);
  expect(find.byType(PayLinksScreen, skipOffstage: false), findsNothing);
  expect(find.byType(JoinOrStartScreen, skipOffstage: false), findsNothing);
  expect(
    GoRouter.of(tester.element(find.byType(HomeScreen))).canPop(),
    isFalse,
  );
  expect(
    find.descendant(
      of: find.byType(HomeScreen),
      matching: find.text('The Usuals'),
    ),
    findsWidgets,
  );
}

/// Taylor, brand new, on [phone] at [scale] times the text: fills in Your
/// profile, joins with the code Sam sent, typed loosely, and lands on Home.
/// Returns the fakes, to read what was saved and joined.
Future<
  ({FakeProfileRepository profiles, FakeCrewRepository crew, String samsGroup})
>
walkInWithSamsCode(WidgetTester tester, Phone phone, double scale) async {
  final world = brandNewTaylor();
  await pumpApp(
    tester,
    auth: world.auth,
    profiles: world.profiles,
    crew: world.crew,
    phone: phone,
    textScale: scale,
  );

  await fillInYourProfile(tester);
  expect(
    world.profiles.latest(taylor.id),
    ProfileDraft(firstName: 'Taylor', birthMonth: 3, birthDay: 9),
  );

  await skipPayLinks(tester);

  // Join or start a group: step 3 of 3, the code as she might type it.
  expect(find.byType(JoinOrStartScreen), findsOneWidget);
  expect(find.byType(AppTabBar), findsNothing);
  expect(find.bySemanticsLabel(strings.stepDotsLabel(3, 3)), findsOneWidget);
  await typeShown(tester, join.codeField, 'k7q 2xm');
  expect(join.buttonOf(tester).label, strings.joinJoinGroup);
  await enterAndWatchForYoureIn(tester);

  expect(world.crew.groupOf(taylor.id), world.samsGroup);
  expectOnHome(tester);
  return (
    profiles: world.profiles,
    crew: world.crew,
    samsGroup: world.samsGroup,
  );
}

/// The phones the walk runs on: an everyday one at the default text, and
/// the smallest and the largest at iPhone's largest text (decision 28).
const walkSizes = [
  (everydayPhone, 1.0),
  (smallestPhone, largestTextScale),
  (largestPhone, largestTextScale),
];

void main() {
  // Text measured at Roboto's real widths, as on an Android phone, so the
  // largest text size lays out as it would there.
  setUpAll(loadRoboto);

  for (final (phone, scale) in walkSizes) {
    final where = 'on the ${phone.name} at ${scale}x text';

    testWidgets('brand new: Your profile, then Join with the code Sam sent, '
        'lands on Home; $where', (tester) async {
      await walkInWithSamsCode(tester, phone, scale);
      expect(tester.takeException(), isNull);
    });

    testWidgets('after that walk, Crew shows her first, then Sam, and '
        'nothing overflows; $where', (tester) async {
      await walkInWithSamsCode(tester, phone, scale);
      expect(tester.takeException(), isNull, reason: 'before Crew');
      await crew.openCrew(tester);
      expect(crew.rowTitles(tester), [strings.crewYou, 'Sam']);
      expect(tester.takeException(), isNull, reason: 'on Crew');
    });
  }

  testWidgets('brand new: Your profile, then Start a new group, lands on '
      'Home, the group hers alone', (tester) async {
    final world = brandNewTaylor();
    await pumpApp(
      tester,
      auth: world.auth,
      profiles: world.profiles,
      crew: world.crew,
    );

    await fillInYourProfile(tester);
    await skipPayLinks(tester);
    await typeShown(tester, join.groupNameField, 'The Usuals');
    expect(join.buttonOf(tester).label, strings.joinCreateGroup('The Usuals'));
    await enterAndWatchForYoureIn(tester);

    final hers = world.crew.groupOf(taylor.id);
    expect(hers, isNotNull);
    expect(hers, isNot(world.samsGroup));
    expectOnHome(tester);

    await crew.openCrew(tester);
    expect(crew.rowTitles(tester), [strings.crewYou]);
    expect(crew.onCrew(find.text(strings.crewOwner)), findsOneWidget);
  });
}
