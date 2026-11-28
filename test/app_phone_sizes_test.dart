import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as_screen.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/crew/crew_screen.dart';
import 'package:rounds/features/events/events_screen.dart';
import 'package:rounds/features/home/home_screen.dart';

import 'support/app_harness.dart';
import 'support/fake_auth.dart';
import 'support/real_font.dart';
import 'support/reachable.dart';

/// The text sizes checked: the default and the largest.
const textScales = [1.0, 2.0];

/// [text] on [screen].
Finder textOn(Type screen, String text) =>
    find.descendant(of: find.byType(screen), matching: find.text(text));

/// Checks the text size really reached the screens, so the test can't pass
/// at the default size by mistake.
void expectTextScale(WidgetTester tester, Type screen, double scale) {
  final context = tester.element(find.byType(screen));
  expect(MediaQuery.textScalerOf(context), TextScaler.linear(scale));
}

/// Checks a tab root's top bar, its avatar and its empty state.
Future<void> expectTabRoot(
  WidgetTester tester,
  Type screen, {
  String? title,
  required String emptyTitle,
  required String emptyMessage,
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
  await expectReachable(tester, textOn(screen, emptyTitle));
  await expectReachable(tester, textOn(screen, emptyMessage));
  expect(tester.takeException(), isNull);
}

void main() {
  // Real letter widths, so "cut short" means cut short on a phone.
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in textScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Sign in as: nothing is clipped $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedOut(),
          phone: phone,
          textScale: scale,
        );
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

        // Home for a new group: its Get started heading and its footnote.
        await expectTabRoot(
          tester,
          HomeScreen,
          emptyTitle: strings.homeNewGetStarted,
          emptyMessage: strings.homeNewFootnoteJoined,
        );

        await tester.tap(tabBarLabel(strings.tabEvents));
        await tester.pumpAndSettle();
        await expectTabRoot(
          tester,
          EventsScreen,
          title: strings.tabEvents,
          emptyTitle: strings.eventsEmptyTitle,
          emptyMessage: strings.eventsEmptyMessage,
        );

        await tester.tap(tabBarLabel(strings.tabCrew));
        await tester.pumpAndSettle();
        await expectTabRoot(
          tester,
          CrewScreen,
          title: strings.tabCrew,
          emptyTitle: strings.crewEmptyTitle,
          emptyMessage: strings.crewEmptyMessage,
        );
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
        expect(tester.takeException(), isNull);
      });
    }
  }
}
