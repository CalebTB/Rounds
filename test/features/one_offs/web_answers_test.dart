// Answers from the web coming over into the app (Sprint 18, Builds line
// 10; Done when 5 and 6 with the fake repository): automatically after a
// sign-in, and with "Answered an invite on the web?" for another email.
import 'package:flutter/widgets.dart' show EditableText;
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/sign_in_landing.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/one_offs/claim/web_answers_code_screen.dart';
import 'package:rounds/features/one_offs/claim/web_answers_email_screen.dart';
import 'package:rounds/features/one_offs/one_off.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

/// A few frames, as a toast and the pages around it come and go, without
/// running out the toast's time as settling would.
Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(AppDurations.durationFast);
  }
}

/// Types the right or wrong [code], and waits out the mint wave and the
/// steps going.
Future<void> typeCode(WidgetTester tester, String code) async {
  await tester.enterText(find.byType(EditableText), code);
  await tester.pump();
  await tester.pump();
  await tester.pump(SignInLanding.shownFor);
  await frames(tester);
}

void main() {
  /// The housewarming as the server lists it for Sam once it is theirs.
  OneOff housewarmingOf(OneOffWorld world) => world.oneOffs.oneOffs[sam.id]!
      .firstWhere((one) => one.eventId == world.housewarming);

  /// Takes the housewarming out of Sam's one-offs and keeps it as a web
  /// answer: by Sam's own email, or by [email].
  void keepOnTheWeb(OneOffWorld world, {String? email}) {
    final row = housewarmingOf(world);
    world.oneOffs.oneOffs[sam.id]!.remove(row);
    if (email == null) {
      world.oneOffs.webAnswers[sam.id] = [row];
    } else {
      world.oneOffs.webAnswersByEmail[email] = [row];
    }
  }

  group('after a sign-in', () {
    testWidgets('answers kept with the account\'s email come over: in the '
        'selector, with a toast saying how many', (tester) async {
      final world = OneOffWorld();
      keepOnTheWeb(world);
      final landing = world.oneOffs.webClaimHold = Completer<void>();
      await world.pump(tester);
      // Signed in and landed before the claim answers: it holds nothing up.
      expect(locationOf(tester), AppRoutes.home);
      expect(world.oneOffs.webClaims, 1);

      landing.complete();
      await frames(tester);
      expect(find.text(strings.webAnswersCameOver(1)), findsOneWidget);
      await tester.pumpAndSettle();
      await pickInMenu(tester, 'Maya’s housewarming');
      expect(locationOf(tester), AppRoutes.oneOffEvent);
    });

    testWidgets('with nothing to bring over, nothing is said', (tester) async {
      final world = OneOffWorld();
      await world.pump(tester);
      expect(world.oneOffs.webClaims, 1);
      expect(find.textContaining('from the web came over'), findsNothing);
    });

    testWidgets('a claim that fails is silent, and runs once a sign-in', (
      tester,
    ) async {
      final world = OneOffWorld();
      world.oneOffs.webClaimFailure = const OneOffsFailure(
        OneOffsProblem.unreachable,
      );
      await world.pump(tester);
      await pickInMenu(tester, 'Maya’s housewarming');
      await pickInMenu(tester, 'The Usuals');
      expect(world.oneOffs.webClaims, 1);
      expect(find.textContaining('from the web came over'), findsNothing);
    });

    testWidgets('someone with no group and no one-off lands inside the first '
        'that came over', (tester) async {
      final world = OneOffWorld(inGroup: false);
      world.oneOffs.oneOffs[sam.id]!.removeWhere(
        (one) => one.eventId != world.housewarming,
      );
      keepOnTheWeb(world);
      final landing = world.oneOffs.webClaimHold = Completer<void>();
      await world.pump(tester);
      final router = routerOfApp(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        AppRoutes.join,
      );

      landing.complete();
      await frames(tester);
      expect(find.text(strings.webAnswersCameOver(1)), findsOneWidget);
      await tester.pumpAndSettle();
      expect(locationOf(tester), AppRoutes.oneOffEvent);
      expect(
        find.descendant(of: pill, matching: find.text('Maya’s housewarming')),
        findsOneWidget,
      );
    });
  });

  group('Answered an invite on the web?', () {
    Future<void> openIt(WidgetTester tester) async {
      await openProfile(tester);
      await tapShown(tester, find.text(strings.webAnswersRow));
      expect(find.byType(WebAnswersEmailScreen), findsOneWidget);
    }

    Future<void> sendTo(WidgetTester tester, String email) async {
      await tester.enterText(find.byType(EditableText), email);
      await tester.pump();
      await tester.tap(find.text(strings.webAnswersSendCode));
      await tester.pumpAndSettle();
    }

    testWidgets('a code to the page\'s email brings its answers over, and '
        'Your profile says how many', (tester) async {
      final world = OneOffWorld();
      keepOnTheWeb(world, email: 'sam.page@example.com');
      await world.pump(tester);
      await openIt(tester);

      await sendTo(tester, ' sam.page@example.com ');
      expect(world.oneOffs.webCodesSent, ['sam.page@example.com']);
      expect(find.byType(WebAnswersCodeScreen), findsOneWidget);
      expect(find.textContaining('sam.page@example.com'), findsOneWidget);

      await typeCode(tester, '123456');
      expect(find.text(strings.webAnswersCameOver(1)), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(WebAnswersEmailScreen), findsNothing);
      expect(find.byType(WebAnswersCodeScreen), findsNothing);
      expect(find.text(strings.webAnswersRow), findsOneWidget);
      routerOf(tester).pop();
      await tester.pumpAndSettle();
      await pickInMenu(tester, 'Maya’s housewarming');
      expect(locationOf(tester), AppRoutes.oneOffEvent);
    });

    testWidgets('a wrong code says so and offers a new one; the right one '
        'still works after it', (tester) async {
      final world = OneOffWorld();
      keepOnTheWeb(world, email: 'sam.page@example.com');
      await world.pump(tester);
      await openIt(tester);
      await sendTo(tester, 'sam.page@example.com');

      await tester.enterText(find.byType(EditableText), '000000');
      await tester.pumpAndSettle();
      expect(find.text(strings.webAnswersCodeWrong), findsOneWidget);
      expect(find.text(strings.codeSendNew), findsOneWidget);
      expect(find.byType(WebAnswersCodeScreen), findsOneWidget);

      await tester.tap(find.text(strings.codeSendNew));
      await tester.pumpAndSettle();
      expect(world.oneOffs.webCodesSent, hasLength(2));
      await typeCode(tester, '123456');
      expect(find.text(strings.webAnswersCameOver(1)), findsOneWidget);
    });

    testWidgets('a right code for an email with nothing says so', (
      tester,
    ) async {
      final world = OneOffWorld();
      await world.pump(tester);
      await openIt(tester);
      await sendTo(tester, 'nobody@example.com');
      await typeCode(tester, '123456');
      expect(find.text(strings.webAnswersNoneFound), findsOneWidget);
    });

    testWidgets('an address that can\'t be one, or too many codes, says so '
        'under the field', (tester) async {
      final world = OneOffWorld();
      await world.pump(tester);
      await openIt(tester);

      world.oneOffs.webCodeFailure = const OneOffsFailure(
        OneOffsProblem.refused,
      );
      await sendTo(tester, 'sam@example');
      expect(find.text(strings.signInInvalidEmail), findsOneWidget);
      expect(find.byType(WebAnswersCodeScreen), findsNothing);

      world.oneOffs.webCodeFailure = const OneOffsFailure(
        OneOffsProblem.tooManyCodes,
      );
      await sendTo(tester, 'sam@example.com');
      expect(find.text(strings.webAnswersTooManyCodes), findsOneWidget);
    });

    testWidgets('a send that can\'t reach the server says so, and Retry '
        'sends it again', (tester) async {
      final world = OneOffWorld();
      await world.pump(tester);
      await openIt(tester);
      world.oneOffs.webCodeFailure = const OneOffsFailure(
        OneOffsProblem.unreachable,
      );
      await sendTo(tester, 'sam@example.com');
      expect(find.text(strings.webAnswersSendFailed), findsOneWidget);

      world.oneOffs.webCodeFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(find.byType(WebAnswersCodeScreen), findsOneWidget);
    });

    testWidgets('Use a different email goes back to the email', (tester) async {
      final world = OneOffWorld();
      await world.pump(tester);
      await openIt(tester);
      await sendTo(tester, 'sam@example.com');
      await tester.tap(find.text(strings.codeUseDifferentEmail));
      await tester.pumpAndSettle();
      expect(find.byType(WebAnswersCodeScreen), findsNothing);
      expect(find.byType(WebAnswersEmailScreen), findsOneWidget);
    });

    testWidgets('both steps hold on the smallest phone at the largest text', (
      tester,
    ) async {
      final world = OneOffWorld();
      await world.pump(
        tester,
        phone: smallestPhone,
        textScale: largestTextScale,
      );
      await openIt(tester);
      expect(tester.takeException(), isNull);
      await sendTo(tester, 'sam@example.com');
      expect(find.byType(WebAnswersCodeScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
