import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/text_field/field_box.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'sign_in_test_world.dart';

/// The danger ring is on the email field.
bool ringedInDanger(WidgetTester tester) =>
    tester.widget<FieldBox>(find.byType(FieldBox).first).hasError;

void main() {
  testWidgets('Send code waits for an address, and the field takes the '
      "phone's email keyboard and address suggestions", (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world, email: '');

    expect(find.text(strings.signInTitle), findsOneWidget);
    expect(find.text(strings.signInNote), findsOneWidget);
    expect(buttonWidget(tester, strings.signInSendCode).onPressed, isNull);
    final field = tester.widget<TextField>(emailField);
    expect(field.keyboardType, TextInputType.emailAddress);
    expect(field.autofillHints, [AutofillHints.email]);
    expect(field.autocorrect, isFalse);
    expect(field.focusNode!.hasFocus, isTrue);

    await tester.enterText(emailField, samsEmail);
    await tester.pump();
    expect(buttonWidget(tester, strings.signInSendCode).onPressed, isNotNull);
  });

  testWidgets('an address with no ending says so under the field and sends '
      'nothing; fixing it takes the error away (MvpEmailError)', (
    tester,
  ) async {
    final world = SignInWorld();
    await openEmail(tester, world, email: 'sam@example');

    await tester.tap(button(strings.signInSendCode));
    await tester.pumpAndSettle();
    expect(find.text(strings.signInInvalidEmail), findsOneWidget);
    expect(ringedInDanger(tester), isTrue);
    expect(world.emailSignIn.sent, isEmpty);
    expect(find.byType(CodeScreen), findsNothing);

    await tester.enterText(emailField, samsEmail);
    await tester.pumpAndSettle();
    expect(find.text(strings.signInInvalidEmail), findsNothing);
    expect(ringedInDanger(tester), isFalse);
  });

  testWidgets('Send code shows it is sending, then pushes Check your email '
      'for the tidied address', (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world, email: '  Sam@Example.com ');
    world.emailSignIn.hold = Completer<void>();

    await tester.tap(button(strings.signInSendCode));
    await tester.pump();
    expect(buttonWidget(tester, strings.signInSendCode).loading, isTrue);
    expect(find.text(strings.signInSendingCode), findsOneWidget);
    expect(world.emailSignIn.sent, [samsEmail]);
    // With a fresh CAPTCHA token of its own.
    expect(world.emailSignIn.sendTokens, ['token-1']);

    world.emailSignIn.hold!.complete();
    await settleMove(tester);
    expect(routerPath(tester), AppRoutes.signInCode);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(
      find.textContaining(samsEmail.substring(0, 4), findRichText: true),
      findsWidgets,
    );
  });

  testWidgets('too many tries says so with the ring left alone, and counts '
      'down on the button by the clock until it can send again '
      '(MvpEmailLimit)', (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world);
    world.emailSignIn.sendError = const SignInFailure(
      SignInProblem.tooManyTries,
      wait: SignInTiming.tooManyTriesWait,
    );

    await tester.tap(button(strings.signInSendCode));
    await tester.pumpAndSettle();
    expect(find.text(strings.signInTooManyTries), findsOneWidget);
    expect(ringedInDanger(tester), isFalse);
    expect(find.text(strings.signInTryAgainIn('2:00')), findsOneWidget);
    expect(
      buttonWidget(tester, strings.signInTryAgainIn('2:00')).onPressed,
      isNull,
    );

    await world.wait(tester, const Duration(seconds: 6));
    expect(find.text(strings.signInTryAgainIn('1:54')), findsOneWidget);

    world.emailSignIn.sendError = null;
    await world.wait(tester, const Duration(minutes: 1, seconds: 54));
    await tester.pumpAndSettle();
    expect(find.text(strings.signInTooManyTries), findsNothing);
    expect(buttonWidget(tester, strings.signInSendCode).onPressed, isNotNull);
    await tester.tap(button(strings.signInSendCode));
    await settleMove(tester);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(world.emailSignIn.sent, [samsEmail, samsEmail]);
  });

  testWidgets('a send to an address that had a code under a minute ago goes '
      'on to that code, its wait counted from when it went', (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world);
    world.emailSignIn.sendError = const SignInFailure(
      SignInProblem.resendTooSoon,
      wait: Duration(seconds: 24),
    );

    await tester.tap(button(strings.signInSendCode));
    await settleMove(tester);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(
      find.text('${strings.codeHelp} ${strings.codeResendIn('0:24')}'),
      findsOneWidget,
    );
  });

  for (final failure in [
    const SignInFailure(SignInProblem.offline),
    const SignInFailure(SignInProblem.other),
    TimeoutException('no answer'),
  ]) {
    testWidgets('a send that fails ($failure) says so in a toast, keeps the '
        'address, and Retry sends again', (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world);
      world.emailSignIn.sendError = failure;

      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      expect(find.text(strings.signInSendFailed), findsOneWidget);
      expect(find.text(strings.toastRetry), findsOneWidget);
      expect(find.byType(EmailScreen), findsOneWidget);
      expect(tester.widget<TextField>(emailField).controller!.text, samsEmail);

      world.emailSignIn.sendError = null;
      await tester.tap(find.text(strings.toastRetry));
      await settleMove(tester);
      expect(find.byType(CodeScreen), findsOneWidget);
      expect(world.emailSignIn.sent, [samsEmail, samsEmail]);
    });
  }

  testWidgets('typing sends the problem toast away', (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world);
    world.emailSignIn.sendError = const SignInFailure(SignInProblem.offline);
    await tester.tap(button(strings.signInSendCode));
    await tester.pumpAndSettle();
    expect(find.text(strings.signInSendFailed), findsOneWidget);

    await tester.enterText(emailField, 'jordan@example.com');
    await tester.pumpAndSettle();
    expect(find.text(strings.signInSendFailed), findsNothing);
  });

  testWidgets("the keyboard's Send key sends the code", (tester) async {
    final world = SignInWorld();
    await openEmail(tester, world);
    expect(
      tester.widget<TextField>(emailField).textInputAction,
      TextInputAction.send,
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await settleMove(tester);
    expect(world.emailSignIn.sent, [samsEmail]);
    expect(find.byType(CodeScreen), findsOneWidget);
  });

  group("Apple's reviewer (decision 10)", () {
    testWidgets('their address moves Send code to a hidden password field '
        'and Sign in, sending no code', (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world, email: reviewersEmail);

      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      expect(world.emailSignIn.sent, isEmpty);
      expect(find.byType(CodeScreen), findsNothing);
      // The label is laid out for both its faces, resting and floated.
      expect(find.text(strings.signInPasswordLabel), findsWidgets);
      expect(button(strings.signInWithPassword), findsOneWidget);
      final password = tester.widget<TextField>(emailField.at(1));
      expect(password.obscureText, isTrue);
      expect(password.autofillHints, [AutofillHints.password]);
      expect(password.focusNode!.hasFocus, isTrue);
      expect(
        buttonWidget(tester, strings.signInWithPassword).onPressed,
        isNull,
      );

      await tester.enterText(emailField.at(1), 'the-review-password');
      await tester.pump();
      await tester.tap(button(strings.signInWithPassword));
      await settleMove(tester);
      await tester.pumpAndSettle();
      expect(world.emailSignIn.passwords, [
        (reviewersEmail, 'the-review-password'),
      ]);
      expect(world.emailSignIn.passwordTokens, ['token-1']);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(EmailScreen), findsNothing);
    });

    testWidgets('a wrong password says so under its field', (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world, email: reviewersEmail);
      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      world.emailSignIn.passwordError = const SignInFailure(
        SignInProblem.wrongPassword,
      );

      await tester.enterText(emailField.at(1), 'not-it');
      await tester.pump();
      await tester.tap(button(strings.signInWithPassword));
      await tester.pumpAndSettle();
      expect(find.text(strings.signInWrongPassword), findsOneWidget);
      expect(find.byType(EmailScreen), findsOneWidget);

      await tester.enterText(emailField.at(1), 'not-it-either');
      await tester.pumpAndSettle();
      expect(find.text(strings.signInWrongPassword), findsNothing);
    });

    testWidgets('changing the address back to anyone else goes back to '
        'sending a code', (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world, email: reviewersEmail);
      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      expect(find.text(strings.signInPasswordLabel), findsWidgets);

      await tester.enterText(emailField.first, samsEmail);
      await tester.pumpAndSettle();
      expect(find.text(strings.signInPasswordLabel), findsNothing);
      expect(button(strings.signInSendCode), findsOneWidget);
    });

    testWidgets("a password sign-in that can't reach the server says so, "
        'and Retry signs in again', (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world, email: reviewersEmail);
      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      world.emailSignIn.passwordError = const SignInFailure(
        SignInProblem.offline,
      );
      await tester.enterText(emailField.at(1), 'the-review-password');
      await tester.pump();
      await tester.tap(button(strings.signInWithPassword));
      await tester.pumpAndSettle();
      expect(find.text(strings.signInPasswordFailed), findsOneWidget);

      world.emailSignIn.passwordError = null;
      await tester.tap(find.text(strings.toastRetry));
      await settleMove(tester);
      await tester.pumpAndSettle();
      expect(world.emailSignIn.passwords, hasLength(2));
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  });

  testWidgets('with no Turnstile site key the code goes with no CAPTCHA '
      'token, and the sign-in carries on as before', (tester) async {
    final world = SignInWorld(siteKey: false);
    await openEmail(tester, world);

    await tester.tap(button(strings.signInSendCode));
    await settleMove(tester);
    expect(world.emailSignIn.sent, [samsEmail]);
    expect(world.emailSignIn.sendTokens, [null]);
    expect(find.byType(CodeScreen), findsOneWidget);
  });
}
