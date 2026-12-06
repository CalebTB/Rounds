// The sign-in screens hold on the smallest and the largest phone, at 1x,
// 2x and about 3.1x text: Welcome, Sign in with each of its states, Log
// in, the reviewer's password step, Check your email waiting, wrong,
// too many tries, expired and ready to resend, and the signed-out screen.
// Every line can be reached, every button seen whole, and no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/signed_out_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'sign_in_test_world.dart';

/// A long address, as a friend's work email could be.
const longEmail = 'alexandra.whitfield-montgomery@consultingpartners.com';

/// The text size really reached [screen].
void expectTextScale(WidgetTester tester, Type screen, double scale) {
  final context = tester.element(find.byType(screen));
  expect(MediaQuery.textScalerOf(context), TextScaler.linear(scale));
}

/// The button whose label is [label] on [screen], found by its label since
/// a button lays out its resting and working faces together.
Finder buttonOn(Type screen, String label) => find.descendant(
  of: find.byType(screen),
  matching: find.byWidgetPredicate(
    (widget) => widget is AppButton && widget.label == label,
  ),
);

/// [text] on [screen].
Finder textOn(Type screen, String text) =>
    find.descendant(of: find.byType(screen), matching: find.text(text));

/// The rich line that holds [part] on [screen].
Finder richWith(Type screen, String part) => find.descendant(
  of: find.byType(screen),
  matching: find.byWidgetPredicate(
    (widget) =>
        widget is RichText &&
        widget.text.toPlainText().replaceAll('​', '').contains(part),
  ),
);

/// Checks each of [lines] and [rich] lines can be reached, each of
/// [buttons] seen whole, and no word on screen broken.
Future<void> expectHolds(
  WidgetTester tester,
  Type screen, {
  List<String> lines = const [],
  List<String> rich = const [],
  List<String> buttons = const [],
}) async {
  expect(tester.takeException(), isNull);
  for (final line in lines) {
    await bringIn(tester, textOn(screen, line), screen);
    await expectReachable(tester, textOn(screen, line), tappable: false);
  }
  for (final part in rich) {
    await bringIn(tester, richWith(screen, part), screen);
    await expectReachable(tester, richWith(screen, part), tappable: false);
  }
  for (final label in buttons) {
    await bringIn(tester, buttonOn(screen, label), screen);
    await expectReachable(tester, buttonOn(screen, label), whole: true);
  }
  expectNoBrokenWords(tester);
  expect(tester.takeException(), isNull);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('Welcome, with its terms line, holds $where', (tester) async {
        await SignInWorld().open(
          tester,
          phone: phone,
          textScale: scale,
          termsPage: Uri.parse('https://roundsapp.test/terms'),
        );
        expectTextScale(tester, WelcomeScreen, scale);
        await expectReachable(
          tester,
          find.text(AppConfig.wordmark),
          tappable: false,
        );
        await expectHolds(
          tester,
          WelcomeScreen,
          lines: [strings.welcomeLine],
          rich: [strings.welcomeTerms(strings.welcomeTermsLink)],
          buttons: [
            strings.welcomeContinueWithEmail,
            strings.welcomeLogIn,
            strings.welcomeSignInAsTestPerson,
          ],
        );
      });

      testWidgets('Sign in, empty and with an invalid address, holds $where', (
        tester,
      ) async {
        final world = SignInWorld();
        await openEmail(
          tester,
          world,
          email: '',
          phone: phone,
          textScale: scale,
        );
        expectTextScale(tester, EmailScreen, scale);
        await expectHolds(
          tester,
          EmailScreen,
          lines: [strings.signInTitle, strings.signInNote],
          buttons: [strings.signInSendCode],
        );

        await tester.enterText(emailField, 'sam@example');
        await tester.pump();
        await tester.tap(buttonOn(EmailScreen, strings.signInSendCode));
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          EmailScreen,
          lines: [strings.signInInvalidEmail],
          buttons: [strings.signInSendCode],
        );
      });

      testWidgets('Sign in with too many tries holds $where', (tester) async {
        final world = SignInWorld();
        await openEmail(tester, world, phone: phone, textScale: scale);
        world.emailSignIn.sendError = const SignInFailure(
          SignInProblem.tooManyTries,
          wait: SignInTiming.tooManyTriesWait,
        );
        await tester.tap(buttonOn(EmailScreen, strings.signInSendCode));
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          EmailScreen,
          lines: [strings.signInTooManyTries],
          buttons: [strings.signInTryAgainIn('2:00')],
        );
      });

      testWidgets("Log in, and the reviewer's password step, hold $where", (
        tester,
      ) async {
        final world = SignInWorld();
        await openEmail(
          tester,
          world,
          logIn: true,
          email: reviewersEmail,
          phone: phone,
          textScale: scale,
        );
        await expectHolds(
          tester,
          EmailScreen,
          lines: [strings.logInTitle, strings.logInNote],
          buttons: [strings.signInSendCode],
        );

        await tester.tap(buttonOn(EmailScreen, strings.signInSendCode));
        await tester.pumpAndSettle();
        world.emailSignIn.passwordError = const SignInFailure(
          SignInProblem.wrongPassword,
        );
        await tester.enterText(emailField.at(1), 'not-it');
        await tester.pump();
        await tester.tap(buttonOn(EmailScreen, strings.signInWithPassword));
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          EmailScreen,
          lines: [strings.signInWrongPassword],
          buttons: [strings.signInWithPassword],
        );
      });

      for (final email in [samsEmail, longEmail]) {
        testWidgets('Check your email for $email, waiting and wrong, holds '
            '$where', (tester) async {
          final world = SignInWorld();
          await openCode(
            tester,
            world,
            email: email,
            phone: phone,
            textScale: scale,
          );
          expectTextScale(tester, CodeScreen, scale);
          await expectHolds(
            tester,
            CodeScreen,
            lines: [
              strings.codeTitle,
              '${strings.codeHelp} ${strings.codeResendIn('1:00')}',
            ],
            rich: [strings.codeNote(email)],
            buttons: [strings.codeUseDifferentEmail],
          );

          await typeCode(tester, '417209');
          await tester.pumpAndSettle();
          await expectHolds(
            tester,
            CodeScreen,
            lines: [strings.codeWrong],
            buttons: [
              strings.signInTryAgainIn('1:00'),
              strings.codeUseDifferentEmail,
            ],
          );
        });
      }

      testWidgets('Check your email, ready to resend and too many tries, '
          'holds $where', (tester) async {
        final world = SignInWorld();
        await openCode(tester, world, phone: phone, textScale: scale);
        await world.wait(tester, SignInTiming.resendAfter);
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          CodeScreen,
          lines: [strings.codeHelp],
          buttons: [strings.codeSendNew, strings.codeUseDifferentEmail],
        );

        world.emailSignIn.checkError = const SignInFailure(
          SignInProblem.tooManyTries,
          wait: SignInTiming.tooManyTriesWait,
        );
        await typeCode(tester, '417209');
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          CodeScreen,
          lines: [strings.signInTooManyTries],
          buttons: [strings.signInTryAgainIn('2:00')],
        );
      });

      testWidgets('Check your email, expired, holds $where', (tester) async {
        final world = SignInWorld();
        await openCode(
          tester,
          world,
          email: longEmail,
          phone: phone,
          textScale: scale,
        );
        world.emailSignIn.wrongCodeFailure = const SignInFailure(
          SignInProblem.expiredCode,
        );
        await world.wait(tester, SignInTiming.codeLasts);
        await typeCode(tester, '417209');
        await tester.pumpAndSettle();
        await expectHolds(
          tester,
          CodeScreen,
          lines: [strings.codeExpiredTitle],
          rich: [strings.codeExpiredNote(longEmail)],
          buttons: [strings.codeSendNew, strings.codeUseDifferentEmail],
        );
      });

      testWidgets('the signed-out screen holds $where', (tester) async {
        await pumpApp(
          tester,
          auth: FakeAuth.signedOut()..lapsed = true,
          phone: phone,
          textScale: scale,
        );
        expectTextScale(tester, SignedOutScreen, scale);
        await expectReachable(
          tester,
          find.byType(BrandLockup),
          tappable: false,
        );
        await expectHolds(
          tester,
          SignedOutScreen,
          lines: [
            strings.signedOutTitle,
            strings.signedOutMessage(AppConfig.appName),
          ],
          buttons: [strings.signedOutSignInAgain],
        );
      });
    }
  }
}
