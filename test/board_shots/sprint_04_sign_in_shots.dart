// Sprint 4 · Sign-in for real: Welcome, the email, Log in and Check your
// email, each as a release build shows it (no "Sign in as" list), opened
// on the sign-in tests' world.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/timing.dart';

import '../features/sign_in/sign_in_test_world.dart';
import '../support/app_harness.dart';
import '../support/fake_auth.dart';
import 'board_shot.dart';

/// The terms page Welcome links once the domain is set, as in a release.
final _terms = Uri.parse('https://roundsapp.net/terms');

/// Puts the keyboard away and lets the screen settle, so no cursor blinks
/// in the picture.
Future<void> _still(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Check your email, the code checked as [code], [after] the code was sent.
Future<void> _codeTyped(
  WidgetTester tester, {
  required String code,
  required Duration after,
  SignInFailure? failure,
}) async {
  final world = SignInWorld();
  await openCode(tester, world);
  if (failure != null) world.emailSignIn.wrongCodeFailure = failure;
  await world.wait(tester, after);
  await typeCode(tester, code);
  await tester.pumpAndSettle();
  await _still(tester);
}

final sprint04Shots = [
  BoardShot(
    board: 'MvpWelcome',
    dark: 'DarkWelcome',
    open: (tester) async {
      await SignInWorld().open(
        tester,
        signInAsOffered: false,
        termsPage: _terms,
      );
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'MvpEmail',
    dark: 'DarkEmail',
    open: (tester) async {
      await openEmail(tester, SignInWorld(), email: '');
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpEmailError',
    dark: 'DarkEmailError',
    open: (tester) async {
      await openEmail(tester, SignInWorld(), email: 'sam@example');
      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpEmailLimit',
    dark: 'DarkEmailLimit',
    open: (tester) async {
      final world = SignInWorld();
      await openEmail(tester, world);
      world.emailSignIn.sendError = const SignInFailure(
        SignInProblem.tooManyTries,
        wait: SignInTiming.tooManyTriesWait,
      );
      await tester.tap(button(strings.signInSendCode));
      await tester.pumpAndSettle();
      await world.wait(tester, const Duration(seconds: 6));
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpLogin',
    dark: 'DarkLogin',
    open: (tester) async {
      await openEmail(tester, SignInWorld(), logIn: true, email: '');
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpCode',
    dark: 'DarkCode',
    open: (tester) async {
      final world = SignInWorld();
      await openCode(tester, world);
      await world.wait(tester, const Duration(seconds: 36));
      await _still(tester);
    },
  ),
  BoardShot(
    board: 'MvpCodeWrong',
    dark: 'DarkCodeWrong',
    open: (tester) => _codeTyped(
      tester,
      code: '417209',
      after: SignInTiming.resendAfter,
    ),
  ),
  BoardShot(
    board: 'MvpCodeExpired',
    dark: 'DarkCodeExpired',
    open: (tester) => _codeTyped(
      tester,
      code: '417209',
      after: SignInTiming.codeLasts,
      failure: const SignInFailure(SignInProblem.expiredCode),
    ),
  ),
  BoardShot(
    board: 'MvpSysSignedOut',
    dark: 'DarkSysSignedOut',
    open: (tester) async {
      final auth = FakeAuth.signedInAs(testPeople.first);
      await pumpApp(tester, auth: auth);
      auth.lapse();
      await tester.pumpAndSettle();
    },
  ),
];
