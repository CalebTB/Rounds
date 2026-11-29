import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/sign_in_landing.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/profile/your_profile_screen.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'sign_in_test_world.dart';

/// The line under the boxes while the resend wait shows [left].
String helperWith(String left) =>
    '${strings.codeHelp} ${strings.codeResendIn(left)}';

/// The status the boxes are drawn in.
CodeEntryStatus statusOf(WidgetTester tester) =>
    tester.widget<AppCodeEntry>(find.byType(AppCodeEntry)).status;

/// The note under the heading, as one string, without the places the
/// address may wrap.
String noteText(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(
        of: find.byType(CodeScreen),
        matching: find.byType(RichText),
      ),
    )
    .map((text) => text.text.toPlainText().replaceAll('​', ''))
    .firstWhere((text) => text.contains(samsEmail));

/// The digits in the hidden field.
String typedCode(WidgetTester tester) =>
    tester.widget<TextField>(codeField).controller!.text;

void main() {
  testWidgets('it names the address in body-strong, takes the code with the '
      'keyboard up, and counts down to a new one (MvpCode)', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);

    expect(routerPath(tester), AppRoutes.signInCode);
    expect(find.text(strings.codeTitle), findsOneWidget);
    expect(noteText(tester), strings.codeNote(samsEmail));
    final spans = <TextSpan>[];
    for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
      text.text.visitChildren((span) {
        if (span is TextSpan) spans.add(span);
        return true;
      });
    }
    final address = spans.firstWhere(
      (span) => (span.text ?? '').startsWith('sam@'),
    );
    expect(address.style!.fontWeight, AppTextStyles.bodyStrong.fontWeight);
    expect(address.style!.color, AppColors.light.text);

    final field = tester.widget<TextField>(codeField);
    expect(field.keyboardType, TextInputType.number);
    expect(field.autofillHints, [AutofillHints.oneTimeCode]);
    expect(field.focusNode!.hasFocus, isTrue);
    expect(find.text(helperWith('1:00')), findsOneWidget);
    expect(button(strings.codeOpenMailApp), findsOneWidget);
    expect(button(strings.codeUseDifferentEmail), findsOneWidget);
    expect(find.text(strings.codeSendNew), findsNothing);

    await world.wait(tester, const Duration(seconds: 36));
    expect(find.text(helperWith('0:24')), findsOneWidget);
  });

  testWidgets('the sixth digit checks the code itself; a right one turns the '
      'boxes mint and, once that is seen, the app goes on to Home', (
    tester,
  ) async {
    final world = SignInWorld();
    await openCode(tester, world);

    await typeCode(tester, '48291');
    expect(world.emailSignIn.checked, isEmpty);
    await typeCode(tester, '3');
    expect(world.emailSignIn.checked, [(samsEmail, '482913')]);
    expect(statusOf(tester), CodeEntryStatus.accepted);
    expect(find.text(strings.codeAccepted), findsOneWidget);

    // Signed in, but the screen stays while the wave runs (Motion 4).
    await tester.pump(SignInLanding.shownFor ~/ 2);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.pump(SignInLanding.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CodeScreen), findsNothing);
  });

  testWidgets('a new person goes on to Your profile, the setup gate taking '
      'over', (tester) async {
    final world = SignInWorld(brandNew: true);
    await openCode(tester, world);

    await typeCode(tester, '482913');
    await tester.pump(SignInLanding.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(YourProfileScreen), findsOneWidget);
    expect(find.byType(CodeScreen), findsNothing);
  });

  testWidgets('a wrong code says so and offers Send a new code in Open mail '
      "app's place; typing again goes back (MvpCodeWrong)", (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    await world.wait(tester, SignInTiming.resendAfter);

    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.wrong);
    expect(find.text(strings.codeWrong), findsOneWidget);
    expect(find.byType(CodeScreen), findsOneWidget);
    expect(button(strings.codeOpenMailApp), findsNothing);
    final sendNew = buttonWidget(tester, strings.codeSendNew);
    expect(sendNew.tone, AppButtonTone.secondary);
    expect(sendNew.size, AppButtonSize.large);
    expect(button(strings.codeUseDifferentEmail), findsOneWidget);

    await typeCode(tester, '4');
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(typedCode(tester), '4');
    expect(find.text(strings.codeWrong), findsNothing);
    expect(button(strings.codeOpenMailApp), findsOneWidget);
  });

  testWidgets('a wrong code inside the resend minute counts down on Send a '
      'new code until it can go', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    await world.wait(tester, const Duration(seconds: 36));

    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(find.text(strings.signInTryAgainIn('0:24')), findsOneWidget);
    expect(
      buttonWidget(tester, strings.signInTryAgainIn('0:24')).onPressed,
      isNull,
    );

    await world.wait(tester, const Duration(seconds: 24));
    await tester.pumpAndSettle();
    await tester.tap(button(strings.codeSendNew));
    await tester.pumpAndSettle();
    expect(world.emailSignIn.sent, [samsEmail, samsEmail]);
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(typedCode(tester), isEmpty);
    expect(find.text(helperWith('1:00')), findsOneWidget);
  });

  testWidgets('an expired code empties the boxes, says so in the heading and '
      'sends a fresh one from the primary button (MvpCodeExpired)', (
    tester,
  ) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.wrongCodeFailure = const SignInFailure(
      SignInProblem.expiredCode,
    );
    await world.wait(tester, SignInTiming.codeLasts);

    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.unavailable);
    expect(find.text(strings.codeExpiredTitle), findsOneWidget);
    expect(find.text(strings.codeTitle), findsNothing);
    expect(noteText(tester), strings.codeExpiredNote(samsEmail));
    expect(tester.widget<TextField>(codeField).enabled, isFalse);
    final sendNew = buttonWidget(tester, strings.codeSendNew);
    expect(sendNew.tone, AppButtonTone.primary);
    expect(button(strings.codeOpenMailApp), findsNothing);

    await tester.tap(button(strings.codeSendNew));
    await tester.pumpAndSettle();
    expect(world.emailSignIn.sent, [samsEmail, samsEmail]);
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(find.text(strings.codeTitle), findsOneWidget);
    expect(typedCode(tester), isEmpty);
    expect(tester.widget<TextField>(codeField).focusNode!.hasFocus, isTrue);
  });

  testWidgets('once the resend wait is over, Send a new code shows, and '
      'sending one starts the wait again', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);

    await world.wait(tester, SignInTiming.resendAfter);
    await tester.pumpAndSettle();
    expect(find.text(strings.codeHelp), findsOneWidget);
    final sendNew = buttonWidget(tester, strings.codeSendNew);
    expect(sendNew.size, AppButtonSize.medium);
    expect(button(strings.codeOpenMailApp), findsOneWidget);

    world.emailSignIn.hold = Completer<void>();
    await tester.tap(button(strings.codeSendNew));
    await tester.pump();
    expect(buttonWidget(tester, strings.codeSendNew).loading, isTrue);
    world.emailSignIn.hold!.complete();
    await tester.pumpAndSettle();
    expect(world.emailSignIn.sent, [samsEmail, samsEmail]);
    expect(find.text(strings.codeSendNew), findsNothing);
    expect(find.text(helperWith('1:00')), findsOneWidget);
  });

  testWidgets('a new code Supabase says is too soon counts down its wait', (
    tester,
  ) async {
    final world = SignInWorld();
    await openCode(tester, world);
    await world.wait(tester, SignInTiming.resendAfter);
    await tester.pumpAndSettle();
    world.emailSignIn.sendError = const SignInFailure(
      SignInProblem.tooManyTries,
      wait: SignInTiming.tooManyTriesWait,
    );

    await tester.tap(button(strings.codeSendNew));
    await tester.pumpAndSettle();
    expect(find.text(helperWith('2:00')), findsOneWidget);
    expect(find.text(strings.codeSendNew), findsNothing);
  });

  testWidgets('too many checks says to wait, on the wrong line', (
    tester,
  ) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.checkError = const SignInFailure(
      SignInProblem.tooManyTries,
      wait: SignInTiming.tooManyTriesWait,
    );

    await typeCode(tester, '417209');
    await tester.pumpAndSettle();
    expect(statusOf(tester), CodeEntryStatus.wrong);
    expect(find.text(strings.signInTooManyTries), findsOneWidget);
    expect(find.text(strings.signInTryAgainIn('2:00')), findsOneWidget);
  });

  testWidgets("a check that can't reach the server says so; Retry checks the "
      'same code again', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.checkError = const SignInFailure(SignInProblem.offline);

    await typeCode(tester, '482913');
    await tester.pumpAndSettle();
    expect(find.text(strings.codeCheckFailed), findsOneWidget);
    expect(statusOf(tester), CodeEntryStatus.entering);
    expect(typedCode(tester), '482913');

    world.emailSignIn.checkError = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pump();
    expect(world.emailSignIn.checked, hasLength(2));
    await tester.pump(SignInLanding.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('a slow check shows the loader line after the quiet wait, and '
      'the screen stays until it answers', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);
    world.emailSignIn.hold = Completer<void>();

    await typeCode(tester, '482913');
    expect(statusOf(tester), CodeEntryStatus.checking);
    await tester.pump(LoadingTiming.quietFor);
    await tester.pump(AppDurations.durationFast);
    expect(find.text(strings.codeChecking), findsOneWidget);

    world.emailSignIn.hold!.complete();
    await tester.pump();
    await tester.pump(SignInLanding.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Use a different email goes back to the email, as it was', (
    tester,
  ) async {
    final world = SignInWorld();
    await openCode(tester, world);

    await tester.tap(button(strings.codeUseDifferentEmail));
    await tester.pumpAndSettle();
    expect(find.byType(CodeScreen), findsNothing);
    expect(find.byType(EmailScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.signIn);
    expect(tester.widget<TextField>(emailField).controller!.text, samsEmail);
  });

  testWidgets('Open mail app opens the phone mail app; when it has none, a '
      'toast says so and Retry tries again', (tester) async {
    final world = SignInWorld();
    await openCode(tester, world);

    await tester.tap(button(strings.codeOpenMailApp));
    await tester.pumpAndSettle();
    expect(world.mail.opened, 1);
    expect(find.text(strings.codeOpenMailAppFailed), findsNothing);

    world.mail.opens = false;
    await tester.tap(button(strings.codeOpenMailApp));
    await tester.pumpAndSettle();
    expect(world.mail.opened, 2);
    expect(find.text(strings.codeOpenMailAppFailed), findsOneWidget);

    world.mail.opens = true;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.mail.opened, 3);
  });

  testWidgets('from Log in it is pushed over Log in, and goes back to it', (
    tester,
  ) async {
    final world = SignInWorld();
    await openEmail(tester, world, logIn: true);
    await tester.tap(button(strings.signInSendCode));
    await settleMove(tester);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.logInCode);

    await tester.tap(find.bySemanticsLabel(strings.topBarBackAlone));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.logIn);
    expect(find.text(strings.logInTitle), findsOneWidget);
  });
}
