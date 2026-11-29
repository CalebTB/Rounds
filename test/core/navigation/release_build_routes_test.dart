// The friends' build has no "Sign in as" (Sprint 4, decision 11), as far
// as a test can see it without a release build: with "Sign in as" not
// offered, as `signInAsOfferedProvider` is in a release build, the router
// is built with no route to the screen at all, not one that is only sent
// away from. In a real release build `kReleaseMode` also keeps the route
// out whatever the provider says; scripts/check_release_guards.py checks
// that every use of the stand-in sits behind it.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as_screen.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/sign_in/welcome_screen.dart';

import '../../features/sign_in/sign_in_test_world.dart';
import '../../support/app_harness.dart';

/// Every route's path in [routes], and in the routes under them.
List<String> pathsIn(List<RouteBase> routes) => [
  for (final route in routes) ...[
    if (route is GoRoute) route.path,
    ...pathsIn(route.routes),
  ],
];

void main() {
  GoRouter routerOf(WidgetTester tester) =>
      GoRouter.of(tester.element(find.byType(WelcomeScreen)));

  testWidgets('as a release build has it, the router has no Sign in as '
      'route at all', (tester) async {
    await SignInWorld().open(tester, signInAsOffered: false);
    final paths = pathsIn(routerOf(tester).configuration.routes);

    expect(paths, contains(AppRoutes.welcome));
    expect(paths, isNot(contains(AppRoutes.signInAsSegment)));
    final found = routerOf(
      tester,
    ).configuration.findMatch(Uri.parse(AppRoutes.signInAs));
    expect(found.isEmpty, isTrue, reason: 'no route matches its place');
    expect(find.text(strings.welcomeSignInAsTestPerson), findsNothing);
  });

  testWidgets('in a development build the route is there, so the check '
      'above can fail', (tester) async {
    await SignInWorld().open(tester);
    final paths = pathsIn(routerOf(tester).configuration.routes);

    expect(paths, contains(AppRoutes.signInAsSegment));
    routerOf(tester).go(AppRoutes.signInAs);
    await tester.pumpAndSettle();
    expect(find.byType(SignInAsScreen), findsOneWidget);
  });
}
