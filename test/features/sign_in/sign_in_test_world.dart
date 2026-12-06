import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_method.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/sign_in/code_screen.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/welcome_terms.dart';

import '../../support/app_harness.dart';
import '../../support/fake_apple_sign_in.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_captcha_tokens.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_email_code_sign_in.dart';
import '../../support/fake_incoming_links.dart';
import '../../support/fake_link_opener.dart';
import '../../support/fake_profile_repository.dart';

/// Sam's address, as a friend would type it.
const samsEmail = 'sam@example.com';

/// Apple's reviewer's address, as the app config would name it.
const reviewersEmail = 'review@example.com';

final sam = testPeople[0];

/// A signed-out phone with the sign-in's fakes. A code that matches, or
/// Sign in with Apple, signs in [person]; by default Sam, who has a
/// profile and a group, so the app goes on to Home. With [brandNew] they have neither, and the setup gate
/// starts at Your profile. Links reach the app through [links]. Each send
/// and password sign-in takes a token from [captcha]; with [siteKey] false
/// there is none, and the app config's empty site key gives no token.
class SignInWorld {
  SignInWorld({
    bool brandNew = false,
    TestPerson? person,
    Uri? firstLink,
    bool siteKey = true,
  }) : person = person ?? sam,
       links = FakeIncomingLinks(first: firstLink),
       captcha = siteKey ? FakeCaptchaTokens() : null {
    emailSignIn = FakeEmailCodeSignIn(
      reviewerEmail: reviewersEmail,
      onSignedIn: () => auth.emit(this.person),
    );
    apple = FakeAppleSignIn(onSignedIn: () => auth.emit(this.person));
    profiles = brandNew
        ? FakeProfileRepository()
        : FakeProfileRepository.everyone();
    crew = brandNew
        ? FakeCrewRepository(caller: () => auth.current?.id, profiles: profiles)
        : FakeCrewRepository.allInOneGroup(
            caller: () => auth.current?.id,
            clock: clock,
          );
  }

  final TestPerson person;
  final auth = FakeAuth.signedOut();
  final clock = FakeClock(testToday);

  /// The links that open the app: [firstLink] started it, if given.
  final FakeIncomingLinks links;
  late final FakeEmailCodeSignIn emailSignIn;

  /// Where each send and password sign-in gets its CAPTCHA token, or null
  /// for the app's own (none, with no site key).
  final FakeCaptchaTokens? captcha;
  late final FakeAppleSignIn apple;
  late final FakeProfileRepository profiles;
  late final FakeCrewRepository crew;

  /// The phone's browser, where Welcome's terms link opens.
  final opener = FakeLinkOpener();

  /// Pumps the app on this world, signed out, on Welcome, whose terms line
  /// links [termsPage], or has no line without one.
  Future<void> open(
    WidgetTester tester, {
    Phone phone = everydayPhone,
    double textScale = 1,
    bool signInAsOffered = true,
    List<SignInMethod>? methods,
    Uri? termsPage,
  }) => pumpApp(
    tester,
    auth: auth,
    emailSignIn: emailSignIn,
    captchaTokens: captcha,
    appleSignIn: apple,
    profiles: profiles,
    crew: crew,
    clock: clock,
    incomingLinks: links,
    phone: phone,
    textScale: textScale,
    signInAsOffered: signInAsOffered,
    signInMethods: methods,
    links: opener,
    overrides: [welcomeTermsPageProvider.overrideWithValue(termsPage)],
  );

  /// Moves the clock on [by], and the screen with it.
  Future<void> wait(WidgetTester tester, Duration by) async {
    clock.current = clock.current.add(by);
    await tester.pump(by);
  }
}

/// The large or medium button labelled [label] on screen.
Finder button(String label) =>
    find.ancestor(of: find.text(label), matching: find.byType(AppButton));

/// The [AppButton] labelled [label].
AppButton buttonWidget(WidgetTester tester, String label) =>
    tester.widget<AppButton>(button(label));

/// The email field's own text field.
Finder get emailField => find.descendant(
  of: find.byType(EmailScreen),
  matching: find.byType(TextField),
);

/// The code's hidden text field.
Finder get codeField => find.descendant(
  of: find.byType(CodeScreen),
  matching: find.byType(TextField),
);

/// Waits out a push or a fade, without waiting for a loader that breathes.
Future<void> settleMove(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
}

/// From Welcome, Continue with email (or Log in, with [logIn]) and the
/// address typed in.
Future<void> openEmail(
  WidgetTester tester,
  SignInWorld world, {
  bool logIn = false,
  String email = samsEmail,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  await world.open(tester, phone: phone, textScale: textScale);
  final way = find.text(
    logIn ? strings.welcomeLogIn : strings.welcomeContinueWithEmail,
  );
  // At large text on a small phone Welcome scrolls.
  await tester.ensureVisible(way);
  await tester.pumpAndSettle();
  await tester.tap(way);
  await tester.pumpAndSettle();
  expect(find.byType(EmailScreen), findsOneWidget);
  if (email.isNotEmpty) {
    await tester.enterText(emailField.first, email);
    await tester.pumpAndSettle();
  }
}

/// On to Check your email, its code sent to [email].
Future<void> openCode(
  WidgetTester tester,
  SignInWorld world, {
  String email = samsEmail,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  await openEmail(
    tester,
    world,
    email: email,
    phone: phone,
    textScale: textScale,
  );
  await tester.ensureVisible(button(strings.signInSendCode));
  await tester.pumpAndSettle();
  await tester.tap(button(strings.signInSendCode));
  await settleMove(tester);
  await tester.pumpAndSettle();
  expect(find.byType(CodeScreen), findsOneWidget);
}

/// Scrolls [screen]'s body until [finder] is built and in view, up or
/// down: at the largest text on a small phone, what is far out of view
/// isn't built at all.
Future<void> bringIn(WidgetTester tester, Finder finder, Type screen) async {
  if (finder.evaluate().isEmpty) {
    final scroll = find
        .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
        .first;
    final position = tester.state<ScrollableState>(scroll).position;
    final down = position.pixels < position.maxScrollExtent / 2;
    await tester.scrollUntilVisible(
      finder,
      down ? AppSpacing.space8 : -AppSpacing.space8,
      scrollable: scroll,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Types [code] into the boxes one key at a time, as on the phone's
/// keyboard. Past the sixth key it is checking: don't wait to settle.
Future<void> typeCode(WidgetTester tester, String code) async {
  await bringIn(tester, codeField, CodeScreen);
  var typed = tester.widget<TextField>(codeField).controller!.text;
  for (final key in code.split('')) {
    typed += key;
    await tester.enterText(codeField, typed);
    await tester.pump();
    typed = tester.widget<TextField>(codeField).controller!.text;
  }
}
