// Sign in with Apple on the screens (Sprint 13): Welcome's third button and
// Log in's, on an iPhone only (decision 2). A sign-in that lands goes on to
// Home; closing Apple's sheet stays put; one that fails says so in a
// problem toast whose Retry tries again.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../support/app_harness.dart';
import 'sign_in_test_world.dart';

final iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);
final android = TargetPlatformVariant.only(TargetPlatform.android);

final appleButton = find.byType(SignInWithAppleButton);

Future<void> tapApple(WidgetTester tester) async {
  await tester.ensureVisible(appleButton);
  await tester.pumpAndSettle();
  await tester.tap(appleButton);
  await tester.pumpAndSettle();
}

Future<void> openLogIn(WidgetTester tester, SignInWorld world) async {
  await openEmail(tester, world, logIn: true, email: '');
}

void main() {
  testWidgets('from Welcome, Sign in with Apple goes on to Home', (
    tester,
  ) async {
    final world = SignInWorld();
    await world.open(tester);
    await tapApple(tester);

    expect(world.apple.tries, 1);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
  }, variant: iPhone);

  testWidgets("closing Apple's sheet stays on Welcome, with nothing said", (
    tester,
  ) async {
    final world = SignInWorld();
    world.apple.cancels = true;
    await world.open(tester);
    await tapApple(tester);

    expect(world.apple.tries, 1);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.text(strings.appleSignInFailed), findsNothing);
  }, variant: iPhone);

  for (final problem in [SignInProblem.offline, SignInProblem.other]) {
    testWidgets('a sign-in that fails ($problem) says so on Welcome, and '
        'Retry tries again', (tester) async {
      final world = SignInWorld();
      world.apple.error = SignInFailure(problem);
      await world.open(tester);
      await tapApple(tester);

      expect(find.text(strings.appleSignInFailed), findsOneWidget);
      expect(find.byType(WelcomeScreen), findsOneWidget);

      world.apple.error = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.apple.tries, 2);
      expect(find.byType(HomeScreen), findsOneWidget);
    }, variant: iPhone);
  }

  testWidgets('Log in has "or" and Apple\'s black button under Send link '
      '(MvpLogin)', (tester) async {
    final world = SignInWorld();
    await openLogIn(tester, world);

    expect(find.text(strings.appleSignInOr), findsOneWidget);
    final apple = tester.widget<SignInWithAppleButton>(appleButton);
    expect(apple.style, SignInWithAppleButtonStyle.black);
    expect(
      tester.getTopLeft(find.text(strings.signInSendCode)).dy,
      lessThan(tester.getTopLeft(find.text(strings.appleSignInOr)).dy),
    );
    expect(
      tester.getTopLeft(find.text(strings.appleSignInOr)).dy,
      lessThan(tester.getTopLeft(appleButton).dy),
    );
  }, variant: iPhone);

  testWidgets('Sign in, from Continue with email, has no Apple under Send '
      'link (MvpEmail)', (tester) async {
    await openEmail(tester, SignInWorld(), email: '');
    expect(find.byType(EmailScreen), findsOneWidget);
    expect(find.text(strings.appleSignInOr), findsNothing);
    expect(appleButton, findsNothing);
  }, variant: iPhone);

  testWidgets('from Log in, Apple signs in, and a failure says so there', (
    tester,
  ) async {
    final world = SignInWorld();
    world.apple.error = const SignInFailure(SignInProblem.offline);
    await openLogIn(tester, world);
    await tapApple(tester);
    expect(find.text(strings.appleSignInFailed), findsOneWidget);

    world.apple.error = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  }, variant: iPhone);

  testWidgets('on an Android phone, Log in has no Apple and no "or"', (
    tester,
  ) async {
    await openLogIn(tester, SignInWorld());
    expect(find.text(strings.appleSignInOr), findsNothing);
    expect(appleButton, findsNothing);
  }, variant: android);

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets("Apple's button holds on the ${phone.name} at the largest "
        'text: Welcome and Log in', (tester) async {
      final world = SignInWorld();
      await world.open(tester, phone: phone, textScale: largestTextScale);
      await tester.ensureVisible(appleButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getSize(appleButton).height, greaterThan(0));

      await tester.ensureVisible(find.text(strings.welcomeLogIn));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.welcomeLogIn));
      await tester.pumpAndSettle();
      await tester.ensureVisible(appleButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(appleButton.hitTestable(), findsOneWidget);
    }, variant: iPhone);
  }
}
