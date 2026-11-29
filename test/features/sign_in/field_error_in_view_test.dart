// A field's error line comes into view as it appears, above the pinned
// button: Log in's wrong password, as Apple's reviewer, and Sign in's
// invalid address, at the largest text on the smallest phone, with and
// without the keyboard up. It scrolls on the motion tokens, and with
// Reduce Motion on it jumps.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_failure.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/sign_in/email_screen.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'sign_in_test_world.dart';

/// iPhone SE's keyboard with its suggestion bar, about.
const keyboard = FakeViewPadding(bottom: 253);

/// Email's scroll area, where the fields are.
Finder get emailScroll => find
    .descendant(of: find.byType(EmailScreen), matching: find.byType(Scrollable))
    .first;

/// Checks [error] is in the scroll area's view and, while the button is
/// pinned under it rather than scrolling with the fields, above the
/// button: wholly, when it fits there; else from its first words, at the
/// top of the view, the rest reached by scrolling.
void expectInView(WidgetTester tester, String error, String button) {
  final line = tester.getRect(find.text(error));
  final view = tester.getRect(emailScroll);
  final pressed = find.ancestor(
    of: find.text(button),
    matching: find.byType(AppButton),
  );
  final pinned = find
      .descendant(of: emailScroll, matching: pressed)
      .evaluate()
      .isEmpty;
  if (pinned) {
    expect(view.bottom, lessThanOrEqualTo(tester.getRect(pressed).top));
  }
  if (line.height <= view.height) {
    expect(line.top, greaterThanOrEqualTo(view.top), reason: '$error above');
    expect(line.bottom, lessThanOrEqualTo(view.bottom), reason: '$error below');
  } else {
    // Its first words at the top, under the line's own space above them.
    expect(line.top, greaterThanOrEqualTo(view.top), reason: '$error above');
    expect(
      line.top,
      lessThanOrEqualTo(view.top + AppSpacing.space2),
      reason: '$error is taller than the view, but not at its top',
    );
  }
}

/// Where the email's scroll area is scrolled to.
double scrolledTo(WidgetTester tester) =>
    tester.state<ScrollableState>(emailScroll).position.pixels;

/// Pumps frame by frame until [error] shows.
Future<void> untilShown(WidgetTester tester, String error) async {
  for (var i = 0; i < 10 && find.text(error).evaluate().isEmpty; i++) {
    await tester.pump();
  }
  expect(find.text(error), findsOneWidget);
}

/// On Log in as Apple's reviewer, the password typed and wrong, sent.
Future<void> sendWrongPassword(
  WidgetTester tester, {
  required bool keyboardUp,
}) async {
  final world = SignInWorld();
  await openEmail(
    tester,
    world,
    logIn: true,
    email: reviewersEmail,
    phone: smallestPhone,
    textScale: largestTextScale,
  );
  await tester.ensureVisible(button(strings.signInSendCode));
  await tester.pumpAndSettle();
  await tester.tap(button(strings.signInSendCode));
  await tester.pumpAndSettle();
  world.emailSignIn.passwordError = const SignInFailure(
    SignInProblem.wrongPassword,
  );
  await tester.enterText(emailField.at(1), 'not-it');
  if (keyboardUp) tester.view.viewInsets = keyboard;
  await tester.pumpAndSettle();
  await tester.ensureVisible(button(strings.signInWithPassword));
  await tester.pumpAndSettle();
  // Scrolled back to the top, as someone who read the heading again.
  await tester.drag(emailScroll, const Offset(0, AppSpacing.space8 * 20));
  await tester.pumpAndSettle();
  await tester.tap(button(strings.signInWithPassword));
}

/// On Sign in with an address that isn't one, sent.
Future<void> sendInvalidEmail(
  WidgetTester tester, {
  required bool keyboardUp,
}) async {
  await openEmail(
    tester,
    SignInWorld(),
    email: 'sam@example',
    phone: smallestPhone,
    textScale: largestTextScale,
  );
  if (keyboardUp) tester.view.viewInsets = keyboard;
  await tester.pumpAndSettle();
  await tester.ensureVisible(button(strings.signInSendCode));
  await tester.pumpAndSettle();
  await tester.drag(emailScroll, const Offset(0, AppSpacing.space8 * 20));
  await tester.pumpAndSettle();
  await tester.tap(button(strings.signInSendCode));
}

void main() {
  setUpAll(loadRoboto);

  for (final keyboardUp in [false, true]) {
    final with_ = keyboardUp ? 'with the keyboard up' : 'with no keyboard';

    testWidgets('a wrong password on Log in, at 3.1x on a 320-wide phone '
        '$with_, scrolls its line into view above the button', (tester) async {
      addTearDown(tester.view.resetViewInsets);
      await sendWrongPassword(tester, keyboardUp: keyboardUp);
      await tester.pumpAndSettle();
      expectInView(
        tester,
        strings.signInWrongPassword,
        strings.signInWithPassword,
      );
      expectNoBrokenWords(tester);
    });

    testWidgets('an invalid address on Sign in, at 3.1x on a 320-wide phone '
        '$with_, scrolls its line into view above the button', (tester) async {
      addTearDown(tester.view.resetViewInsets);
      await sendInvalidEmail(tester, keyboardUp: keyboardUp);
      await tester.pumpAndSettle();
      expectInView(tester, strings.signInInvalidEmail, strings.signInSendCode);
      expectNoBrokenWords(tester);
    });
  }

  testWidgets('it scrolls on the motion tokens: on its way a frame after the '
      'line appears, there by durationBase', (tester) async {
    await sendWrongPassword(tester, keyboardUp: false);
    await untilShown(tester, strings.signInWrongPassword);
    final from = scrolledTo(tester);
    // The scroll's first frame, then part of its way.
    await tester.pump();
    await tester.pump(AppDurations.durationFast);
    final on = scrolledTo(tester);
    await tester.pump(AppDurations.durationBase);
    final to = scrolledTo(tester);
    expect(on, greaterThan(from));
    expect(on, lessThan(to));
    expectInView(
      tester,
      strings.signInWrongPassword,
      strings.signInWithPassword,
    );
    await tester.pumpAndSettle();
    expect(scrolledTo(tester), to);
  });

  testWidgets('with Reduce Motion on it jumps into view', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await sendWrongPassword(tester, keyboardUp: false);
    await untilShown(tester, strings.signInWrongPassword);
    await tester.pump();
    final at = scrolledTo(tester);
    expectInView(
      tester,
      strings.signInWrongPassword,
      strings.signInWithPassword,
    );
    await tester.pumpAndSettle();
    expect(scrolledTo(tester), at);
  });
}
