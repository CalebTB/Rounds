// The link in the sign-in email (Sprint 13, decision 1): one email carries
// a link and a code, and either works. Tapped on this phone, the link signs
// in with no code typed, and Check your email moves on by itself. The
// screens say the boards' link words again.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/code_screen.dart';

import '../../support/app_harness.dart';
import 'sign_in_test_world.dart';

const email = 'caleb@example.com';

void main() {
  testWidgets('Check your email moves on to Home when the link signs in, '
      'with no code typed', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);

    // The link signed in (decision 28, `sign_in_link_test`): the auth
    // service hears it, as it does any sign-in.
    world.auth.emit(world.person);
    await tester.pumpAndSettle();

    expect(world.emailSignIn.checked, isEmpty);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CodeScreen), findsNothing);
  });

  testWidgets('from Log in too, the link moves Check your email on', (
    tester,
  ) async {
    final world = SignInWorld();
    await openEmail(tester, world, logIn: true);
    await tester.tap(button(strings.signInSendCode));
    await tester.pumpAndSettle();
    expect(find.byType(CodeScreen), findsOneWidget);

    world.auth.emit(world.person);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Sign in says a link and a code, and its button Send link '
      '(MvpEmail)', (tester) async {
    await openEmail(tester, SignInWorld(), email: '');
    expect(
      find.text(
        'We’ll send a link and a 6-digit code to sign you in. '
        'No password to remember.',
      ),
      findsOneWidget,
    );
    expect(find.text('Send link'), findsOneWidget);
  });

  testWidgets('Log in says a link and a code (MvpLogin)', (tester) async {
    await openEmail(tester, SignInWorld(), logIn: true, email: '');
    expect(
      find.text(
        'Enter the email you signed up with and we’ll send a link and a '
        'code.',
      ),
      findsOneWidget,
    );
    expect(find.text('Send link'), findsOneWidget);
  });

  testWidgets('Check your email says to tap the link or type the code '
      '(MvpCode)', (tester) async {
    await openCode(tester, SignInWorld());
    expect(
      find.textContaining(
        'Tap the link on this phone, or type the code.',
        findRichText: true,
      ),
      findsOneWidget,
    );
  });

  test("the rest of the boards' link words", () {
    expect(
      strings.codeNote(email),
      'We sent a link and a 6-digit code to $email. Tap the link on this '
      'phone, or type the code.',
    );
    expect(
      strings.codeExpiredNote(email),
      'Links and codes only last a short while. We can send a fresh one to '
      '$email.',
    );
    expect(
      strings.signInTooManyTries,
      'Too many tries. Wait a couple of minutes, then ask for a new link.',
    );
    expect(
      strings.codeWrong,
      'That code didn’t match. Check the email and try again.',
    );
  });
}
