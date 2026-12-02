import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as_screen.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_birthday_card.dart';
import 'package:rounds/features/crew/crew_member_row.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/home/home_screen.dart';

import 'support/app_harness.dart';
import 'support/fake_auth.dart';
import 'support/real_font.dart';
import 'support/reachable.dart';

/// The group everyone is in, in `pumpApp`'s default crew.
const groupName = 'The Usuals';

/// [text] on [screen].
Finder textOn(Type screen, String text) =>
    find.descendant(of: find.byType(screen), matching: find.text(text));

/// Checks the text size really reached the screens, so the test can't pass
/// at the default size by mistake.
void expectTextScale(WidgetTester tester, Type screen, double scale) {
  final context = tester.element(find.byType(screen));
  expect(MediaQuery.textScalerOf(context), TextScaler.linear(scale));
}

/// The button labelled [label] on [screen]. A button lays out its idle and
/// working faces together, so it is found by its label, not its text.
Finder buttonOn(Type screen, String label) => find.descendant(
  of: find.byType(screen),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == label,
  ),
);

/// Checks a tab root: its top bar ([title], or the lockup on Home), its
/// avatar, then each of its [lines] of words, each of its [rows] and every
/// line of words in it, and each of its [buttons] seen whole, scrolling to
/// each in turn, and no word on screen broken. A row with no tap of its
/// own isn't hit at its middle, so its words are what show it isn't
/// covered.
Future<void> expectTabRoot(
  WidgetTester tester,
  Type screen, {
  String? title,
  required List<String> lines,
  List<Finder> rows = const [],
  List<String> buttons = const [],
}) async {
  expect(tester.takeException(), isNull);
  if (title != null) {
    await expectReachable(tester, topBarText(title));
  } else {
    await expectReachable(tester, find.byType(BrandLockup), tappable: false);
  }
  await expectReachable(
    tester,
    find.descendant(
      of: find.byType(screen),
      matching: find.byType(AccountButton),
    ),
    tappable: false,
  );
  for (final line in lines) {
    await expectReachable(tester, textOn(screen, line));
  }
  for (final row in rows) {
    await expectReachable(tester, row, tappable: false);
    final words = find.descendant(of: row, matching: find.byType(Text));
    expect(words, findsWidgets);
    for (var i = 0; i < words.evaluate().length; i++) {
      await expectReachable(tester, words.at(i));
    }
  }
  for (final label in buttons) {
    await expectReachable(tester, buttonOn(screen, label), whole: true);
  }
  expectNoBrokenWords(tester);
  expect(tester.takeException(), isNull);
}

void main() {
  // Real letter widths, so "cut short" means cut short on a phone.
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Sign in as: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedOut(),
          phone: phone,
          textScale: scale,
        );
        // Welcome's quiet link, in a development build (decision 11).
        await tester.ensureVisible(
          find.text(strings.welcomeSignInAsTestPerson),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.welcomeSignInAsTestPerson));
        await tester.pumpAndSettle();
        expectTextScale(tester, SignInAsScreen, scale);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, topBarText(strings.signInAsTitle));
        await expectReachable(
          tester,
          textOn(SignInAsScreen, strings.signInAsNote),
        );
        for (final person in testPeople) {
          await expectReachable(
            tester,
            textOn(SignInAsScreen, person.firstName),
          );
        }
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('each tab root: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(testPeople.first),
          phone: phone,
          textScale: scale,
        );
        expectTextScale(tester, HomeScreen, scale);
        for (final label in [
          strings.tabHome,
          strings.tabEvents,
          strings.tabCrew,
        ]) {
          await expectReachable(tester, tabBarLabel(label));
        }

        // Home for a group everyone is in (MvpHomeNewJoined): the large
        // title, the group's card, Get started's two steps and the
        // footnote.
        final friends = testPeople.skip(1).toList();
        await expectTabRoot(
          tester,
          HomeScreen,
          lines: [
            strings.tabHome,
            // The card draws its overline in capitals.
            strings.homeNewYourGroup.toUpperCase(),
            groupName,
            strings.homeNewFriendsJoined(friends.length),
            strings.homeNewGetStarted,
            strings.homeNewInviteTitle,
            strings.homeNewJoinedMore(
              friends[0].firstName,
              friends[1].firstName,
              friends[2].firstName,
              friends.length - 3,
            ),
            strings.homeNewEventTitle,
            strings.homeNewEventNote,
            strings.homeNewFootnoteJoined,
          ],
          buttons: [strings.homeNewInviteMore, strings.homeNewStart],
        );

        await tester.tap(tabBarLabel(strings.tabEvents));
        await tester.pumpAndSettle();
        await expectTabRoot(
          tester,
          EventsScreen,
          title: strings.tabEvents,
          lines: [
            strings.eventsEmptyTitle,
            strings.eventsEmptyMessage(groupName),
          ],
          buttons: [strings.eventsStartEvent],
        );

        // Crew (MvpCrew): Group settings in the top bar, the group's card
        // with Invite, the next three birthdays (Sprint 8), then Members,
        // you first with the Owner chip, and every row whole, its name and
        // birthday line too. The names show on the birthday cards as well,
        // so they are checked in their rows.
        await tester.tap(tabBarLabel(strings.tabCrew));
        await tester.pumpAndSettle();
        final rows = find.descendant(
          of: find.byType(CrewScreen),
          matching: find.byType(CrewMemberRow),
        );
        expect(rows, findsNWidgets(testPeople.length));
        await expectTabRoot(
          tester,
          CrewScreen,
          title: strings.tabCrew,
          lines: [
            groupName,
            strings.crewMemberCount(testPeople.length),
            strings.birthdaysHeading,
            strings.crewMembersHeading,
            strings.crewOwner,
          ],
          rows: [for (var i = 0; i < testPeople.length; i++) rows.at(i)],
          buttons: [strings.crewInvite],
        );
        await expectReachable(
          tester,
          find.descendant(
            of: find.byType(CrewScreen),
            matching: find.byType(AppIconButton),
          ),
          whole: true,
        );
        final birthdays = find.descendant(
          of: find.byType(CrewScreen),
          matching: find.byType(CrewBirthdayCard),
        );
        expect(birthdays, findsNWidgets(3));
        for (var i = 0; i < 3; i++) {
          await expectReachable(
            tester,
            birthdays.at(i),
            whole: true,
            tappable: false,
          );
        }
      });

      testWidgets('the sign-out sheet: nothing is clipped $where', (
        tester,
      ) async {
        final sam = testPeople.first;
        await pumpApp(
          tester,
          auth: FakeAuth.signedInAs(sam),
          phone: phone,
          textScale: scale,
        );
        await tester.tap(find.byType(AccountButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Every line of words in the sheet, read by scrolling if need be,
        // and every button seen whole.
        final sheet = find.byType(AppSheetPanel);
        final buttons = find.descendant(
          of: sheet,
          matching: find.byType(AppButton),
        );
        final words = [
          for (final element
              in find
                  .descendant(of: sheet, matching: find.byType(Text))
                  .evaluate())
            if (find
                .ancestor(
                  of: find.byElementPredicate((e) => e == element),
                  matching: find.byType(AppButton),
                )
                .evaluate()
                .isEmpty)
              find.byElementPredicate((e) => e == element),
        ];
        expect(words, isNotEmpty);
        expect(buttons, findsWidgets);
        for (final line in words) {
          await expectReachable(tester, line);
        }
        for (var i = 0; i < buttons.evaluate().length; i++) {
          await expectReachable(tester, buttons.at(i), whole: true);
        }
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
