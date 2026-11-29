import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/session_lapse.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/sign_in_landing.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/sign_in/signed_out_screen.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/router_path.dart';
import 'sign_in_test_world.dart';

void main() {
  testWidgets('a session that lapses shows You have been signed out, with '
      'the lockup and Sign in again (MvpSysSignedOut)', (tester) async {
    final auth = FakeAuth.signedInAs(testPeople.first);
    await pumpApp(tester, auth: auth);
    expect(find.byType(HomeScreen), findsOneWidget);

    auth.lapse();
    await tester.pumpAndSettle();
    expect(find.byType(SignedOutScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);
    expect(routerPath(tester), AppRoutes.signedOut);
    expect(find.text(strings.signedOutTitle), findsOneWidget);
    expect(
      find.text(strings.signedOutMessage(AppConfig.appName)),
      findsOneWidget,
    );
    expect(find.byType(BrandLockup), findsOneWidget);
    final again = buttonWidget(tester, strings.signedOutSignInAgain);
    expect(again.tone, AppButtonTone.primary);
    expect(again.size, AppButtonSize.medium);
    expect(again.icon, isNull);
  });

  testWidgets('a cold start whose stored session lapsed opens on it', (
    tester,
  ) async {
    await pumpApp(tester, auth: FakeAuth.signedOut()..lapsed = true);
    expect(find.byType(SignedOutScreen), findsOneWidget);
    expect(find.byType(WelcomeScreen), findsNothing);
  });

  testWidgets('Sign in again is done with the lapse and goes to Welcome', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(testPeople.first);
    await pumpApp(tester, auth: auth);
    auth.lapse();
    await tester.pumpAndSettle();

    await tester.tap(find.text(strings.signedOutSignInAgain));
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(SignedOutScreen), findsNothing);
    expect(routerPath(tester), AppRoutes.welcome);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(WelcomeScreen)),
    );
    expect(container.read(sessionStateProvider), SessionState.signedOut);
  });

  testWidgets('a sign-out the person chose goes to Welcome, not the '
      'signed-out screen (decision 6)', (tester) async {
    final auth = FakeAuth.signedInAs(testPeople.first);
    await pumpApp(tester, auth: auth);
    auth.emit(null);
    await tester.pumpAndSettle();
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(SignedOutScreen), findsNothing);
  });

  testWidgets('after a lapse, Sign in again and a new code lead back to '
      'Home', (tester) async {
    final world = SignInWorld();
    await world.open(tester);
    world.auth.emit(sam);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);

    world.auth.lapse();
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.signedOutSignInAgain));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.welcomeContinueWithEmail));
    await tester.pumpAndSettle();
    await tester.enterText(emailField, samsEmail);
    await tester.pump();
    await tester.tap(button(strings.signInSendCode));
    await settleMove(tester);
    await typeCode(tester, world.emailSignIn.rightCode);
    await tester.pump(SignInLanding.shownFor);
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(SignedOutScreen), findsNothing);
  });
}
