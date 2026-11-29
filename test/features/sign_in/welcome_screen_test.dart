import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/sign_in_method.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as_screen.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/sign_in/email_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'sign_in_test_world.dart';

void main() {
  testWidgets('signed out, the app opens on Welcome: the wordmark, the line, '
      'Continue with email and Log in, with no Apple and no Terms', (
    tester,
  ) async {
    await SignInWorld().open(tester);

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.welcome);
    expect(find.text(AppConfig.wordmark), findsOneWidget);
    expect(find.text(strings.welcomeLine), findsOneWidget);
    expect(button(strings.welcomeContinueWithEmail), findsOneWidget);
    expect(button(strings.welcomeLogIn), findsOneWidget);
    expect(find.text(strings.welcomeContinueWithApple), findsNothing);
    expect(find.textContaining('Terms'), findsNothing);
    expect(find.byType(AppTabBar), findsNothing);

    final email = buttonWidget(tester, strings.welcomeContinueWithEmail);
    expect(email.tone, AppButtonTone.accent);
    expect(email.size, AppButtonSize.large);
    final logIn = buttonWidget(tester, strings.welcomeLogIn);
    expect(logIn.tone, AppButtonTone.onPlum);
    expect(logIn.size, AppButtonSize.medium);
    final ground = tester.widget<Scaffold>(
      find.descendant(
        of: find.byType(WelcomeScreen),
        matching: find.byType(Scaffold),
      ),
    );
    expect(ground.backgroundColor, AppColors.light.plum);
  });

  testWidgets('a screen reader hears the app name once for the mark and the '
      'wordmark, as a heading', (tester) async {
    final semantics = tester.ensureSemantics();
    await SignInWorld().open(tester);
    expect(find.bySemanticsLabel(AppConfig.appName), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(AppConfig.appName)),
      matchesSemantics(label: AppConfig.appName, isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('Continue with email pushes Sign in; its back returns', (
    tester,
  ) async {
    await SignInWorld().open(tester);
    await tester.tap(find.text(strings.welcomeContinueWithEmail));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.signIn);
    expect(find.text(strings.signInTitle), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(strings.topBarBackAlone));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.welcome);
    expect(find.byType(EmailScreen), findsNothing);
  });

  testWidgets(
    'the status bar is light on Welcome\'s plum only: pushing Sign in turns '
    'it dark, and back on Welcome it is light again',
    (tester) async {
      await SignInWorld().open(tester);
      expectBars(SystemChrome.latestStyle, light: true);

      await tester.tap(find.text(strings.welcomeContinueWithEmail));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.signIn);
      expectBars(SystemChrome.latestStyle, light: false);

      await tester.tap(find.bySemanticsLabel(strings.topBarBackAlone));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.welcome);
      expectBars(SystemChrome.latestStyle, light: true);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets('on iPhone too, the status bar is dark on Sign in after '
      'Welcome', (tester) async {
    await SignInWorld().open(tester);
    expectBars(SystemChrome.latestStyle, light: true);
    await tester.tap(find.text(strings.welcomeLogIn));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.logIn);
    expectBars(SystemChrome.latestStyle, light: false);
  });

  testWidgets('Log in pushes the same screen with its own heading', (
    tester,
  ) async {
    await SignInWorld().open(tester);
    await tester.tap(find.text(strings.welcomeLogIn));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.logIn);
    expect(find.text(strings.logInTitle), findsOneWidget);
    expect(find.text(strings.logInNote), findsOneWidget);
    expect(find.text(strings.signInTitle), findsNothing);
    expect(find.text(strings.welcomeContinueWithApple), findsNothing);
  });

  testWidgets('in a development build a quiet link opens Sign in as', (
    tester,
  ) async {
    await SignInWorld().open(tester);
    final link = buttonWidget(tester, strings.welcomeSignInAsTestPerson);
    expect(link.size, AppButtonSize.small);
    await tester.tap(find.text(strings.welcomeSignInAsTestPerson));
    await tester.pumpAndSettle();
    expect(find.byType(SignInAsScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.signInAs);
  });

  testWidgets('as a release build has it, there is no Sign in as: no link, '
      'and its place leads to Welcome', (tester) async {
    await SignInWorld().open(tester, signInAsOffered: false);
    expect(find.text(strings.welcomeSignInAsTestPerson), findsNothing);

    GoRouter.of(
      tester.element(find.byType(WelcomeScreen)),
    ).go(AppRoutes.signInAs);
    await tester.pumpAndSettle();
    expect(find.byType(SignInAsScreen), findsNothing);
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(routerPath(tester), AppRoutes.welcome);
  });

  testWidgets('Apple shows only once the app config switches it on', (
    tester,
  ) async {
    await SignInWorld().open(
      tester,
      methods: const [SignInMethod.email, SignInMethod.apple],
    );
    expect(button(strings.welcomeContinueWithApple), findsOneWidget);
    expect(find.text(strings.welcomeContinueWithGoogle), findsNothing);
    final order = [
      strings.welcomeContinueWithEmail,
      strings.welcomeContinueWithApple,
      strings.welcomeLogIn,
    ].map((label) => tester.getTopLeft(find.text(label)).dy).toList();
    expect(order, [...order]..sort());
  });

  testWidgets('with email switched off, neither Continue with email nor Log '
      'in shows', (tester) async {
    await SignInWorld().open(tester, methods: const []);
    expect(find.text(strings.welcomeContinueWithEmail), findsNothing);
    expect(find.text(strings.welcomeLogIn), findsNothing);
  });
}

/// Checks [style] draws the status bar's clock and icons light (on a dark
/// ground) or dark (on a light one), as iPhone (`statusBarBrightness`, the
/// ground's) and Android (`statusBarIconBrightness`, the icons') each read
/// it.
void expectBars(SystemUiOverlayStyle? style, {required bool light}) {
  expect(style, isNotNull);
  expect(
    style!.statusBarBrightness,
    light ? Brightness.dark : Brightness.light,
    reason: 'iPhone reads the ground',
  );
  expect(
    style.statusBarIconBrightness,
    light ? Brightness.light : Brightness.dark,
    reason: 'Android reads the icons',
  );
}
