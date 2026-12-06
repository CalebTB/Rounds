import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/account_button.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as_screen.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:rounds/features/you/you_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

/// [person]'s row in the "Sign in as" list.
Finder rowOf(TestPerson person) => find.ancestor(
  of: find.text(person.firstName),
  matching: find.byType(AppListRow),
);

/// [person]'s name in their row: where a finger lands to pick them.
Finder nameOf(TestPerson person) => find.descendant(
  of: find.byType(SignInAsScreen),
  matching: find.text(person.firstName),
);

/// Signed out on Welcome, then its "Sign in as a test person" link, as in
/// a development build (decision 11).
Future<void> openTheList(
  WidgetTester tester, {
  required FakeAuth auth,
  FakeSignInAs? signInAs,
}) async {
  await pumpApp(tester, auth: auth, signInAs: signInAs);
  expect(find.byType(WelcomeScreen), findsOneWidget);
  await tester.tap(find.text(strings.welcomeSignInAsTestPerson));
  await tester.pumpAndSettle();
}

/// Checks the "Sign in as" list is showing, with all seven people.
void expectTheList() {
  expect(find.byType(SignInAsScreen), findsOneWidget);
  expect(topBarText(strings.signInAsTitle), findsOneWidget);
  expect(find.byType(HomeScreen), findsNothing);
  for (final person in testPeople) {
    expect(rowOf(person), findsOneWidget, reason: person.firstName);
  }
}

void main() {
  testWidgets('signed out, Welcome links to Sign in as, with all seven '
      'people', (tester) async {
    await openTheList(tester, auth: FakeAuth.signedOut());

    expectTheList();
    expect(find.byType(AppListRow), findsNWidgets(testPeople.length));
    expect(find.byType(AppTabBar), findsNothing);
  });

  testWidgets('picking Jordan signs in as Jordan and opens Home as them, and '
      'signing out returns to Welcome', (tester) async {
    final auth = FakeAuth.signedOut();
    final signInAs = FakeSignInAs();
    await openTheList(tester, auth: auth, signInAs: signInAs);

    await tester.tap(nameOf(jordan));
    await tester.pumpAndSettle();
    expect(signInAs.picked, [jordan]);
    // No Turnstile site key in tests, so no CAPTCHA token.
    expect(signInAs.tokens, [null]);

    auth.emit(jordan);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SignInAsScreen), findsNothing);
    final avatar = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(AccountButton),
    );
    expect(
      find.descendant(of: avatar, matching: find.text(jordan.firstName[0])),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(jordan.firstName), findsOneWidget);

    // Your initial opens Your profile, whose Settings has Sign out
    // (Sprint 11); signing out is the auth service's either way.
    await tester.tap(avatar);
    await tester.pumpAndSettle();
    expect(find.byType(YouScreen), findsOneWidget);

    await auth.signOut();
    expect(auth.signOuts, 1);
    auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(SignInAsScreen), findsNothing);
    expect(find.byType(HomeScreen), findsNothing);
  });

  testWidgets(
    'a failed sign-in shows the problem toast and stays on the list',
    (tester) async {
      final auth = FakeAuth.signedOut();
      final signInAs = FakeSignInAs()..error = Exception('Supabase is down');
      await openTheList(tester, auth: auth, signInAs: signInAs);

      await tester.tap(nameOf(jordan));
      await tester.pumpAndSettle();

      expect(find.text(strings.signInAsFailed(jordan.firstName)), findsOne);
      expect(find.text(strings.toastRetry), findsOneWidget);
      expectTheList();

      // Every row can be picked again.
      await tester.tap(nameOf(sam));
      await tester.pumpAndSettle();
      expect(signInAs.picked, [jordan, sam]);
    },
  );

  testWidgets('no row can be picked again while a sign-in is in flight', (
    tester,
  ) async {
    final auth = FakeAuth.signedOut();
    final signInAs = FakeSignInAs()..hold = Completer<void>();
    await openTheList(tester, auth: auth, signInAs: signInAs);

    // Two quick taps, before the list has redrawn.
    await tester.tap(nameOf(jordan));
    await tester.tap(nameOf(jordan));
    await tester.pump();
    expect(signInAs.picked, [jordan]);

    // Once it has redrawn: Jordan's row shows the loader, and neither it
    // nor anyone else's row starts a second sign-in.
    expect(
      find.descendant(of: rowOf(jordan), matching: find.byType(CirclesLoader)),
      findsOneWidget,
    );
    expect(nameOf(jordan).hitTestable(), findsOneWidget);
    expect(nameOf(sam).hitTestable(), findsOneWidget);
    await tester.tap(nameOf(jordan));
    await tester.tap(nameOf(sam));
    await tester.pump();
    expect(signInAs.picked, [jordan]);

    signInAs.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CirclesLoader), findsNothing);
    expectTheList();
  });
}
