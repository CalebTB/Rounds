// The sign-in email's button (Sprint 13, decision 28) links straight to the
// app with the email's token hash, so it opens Rounds from any mail app,
// Gmail's too. The app signs in with the hash by itself; a link that has
// run out or was used says so, on Check your email or on Welcome.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_email_code_sign_in.dart';
import '../../support/fake_incoming_links.dart';
import 'sign_in_test_world.dart';

const hash = 'pkce_1a2b3c';
final link = Uri.parse('rounds://auth?token_hash=$hash&type=email');

void main() {
  testWidgets('on Check your email, the link signs in with its token hash '
      'and moves on to Home, no code typed', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);

    world.links.open(link);
    await tester.pumpAndSettle();

    expect(world.emailSignIn.links, [hash]);
    expect(world.emailSignIn.checked, isEmpty);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CodeScreen), findsNothing);
  });

  testWidgets('the link that started the app signs in from Welcome', (
    tester,
  ) async {
    final world = SignInWorld(firstLink: link);
    await world.open(tester);

    expect(world.emailSignIn.links, [hash]);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
  });

  testWidgets('on Check your email, a link that has run out or was used '
      'shows the expired heading and offers a new code', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.linkError = const SignInFailure(
      SignInProblem.expiredCode,
    );

    world.links.open(link);
    await tester.pumpAndSettle();

    expect(find.byType(CodeScreen), findsOneWidget);
    expect(find.text(strings.codeExpiredTitle), findsOneWidget);
    expect(find.text(strings.signInLinkExpired), findsNothing);

    // Once the minute since the email is up, a new code can go.
    await world.wait(tester, SignInTiming.resendAfter);
    await tester.pumpAndSettle();
    expect(
      buttonWidget(tester, strings.codeSendNew).tone,
      AppButtonTone.primary,
    );
  });

  testWidgets('on Check your email, a link that couldn\'t be checked says '
      'so; Retry tries the same link and signs in', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.linkError = const SignInFailure(SignInProblem.offline);

    world.links.open(link);
    await tester.pumpAndSettle();
    expect(find.text(strings.signInLinkFailed), findsOneWidget);
    expect(find.text(strings.codeExpiredTitle), findsNothing);

    world.emailSignIn.linkError = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();

    expect(world.emailSignIn.links, [hash, hash]);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('on Welcome, a link that has run out says so; Retry opens Log '
      'in for a new email', (tester) async {
    final world = SignInWorld(firstLink: link);
    world.emailSignIn.linkError = const SignInFailure(
      SignInProblem.expiredCode,
    );
    await world.open(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text(strings.signInLinkExpired), findsOneWidget);

    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.byType(EmailScreen), findsOneWidget);
  });

  testWidgets('on Welcome, too many tries says so', (tester) async {
    final world = SignInWorld(firstLink: link);
    world.emailSignIn.linkError = const SignInFailure(
      SignInProblem.tooManyTries,
      wait: Duration(minutes: 2),
    );
    await world.open(tester);

    expect(find.text(strings.signInTooManyTries), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('signed in already, an old email\'s link does nothing', (
    tester,
  ) async {
    final emailSignIn = FakeEmailCodeSignIn();
    await pumpApp(
      tester,
      auth: FakeAuth.signedInAs(testPeople[0]),
      emailSignIn: emailSignIn,
      incomingLinks: FakeIncomingLinks(first: link),
    );

    expect(emailSignIn.links, isEmpty);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
