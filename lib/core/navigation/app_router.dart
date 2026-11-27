import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_providers.dart';
import '../auth/stand_in/sign_in_as_screen.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import 'app_tabs.dart';
import 'auth_redirect.dart';

/// The app's routes: "Sign in as" while signed out, the tabs once signed
/// in. It follows sign-in and sign-out on its own.
final routerProvider = Provider<GoRouter>((ref) {
  final signedIn = ValueNotifier(ref.read(authServiceProvider).current != null);
  ref.listen(signedInPersonProvider, (_, next) {
    if (next.hasValue) signedIn.value = next.value != null;
  });

  final router = GoRouter(
    initialLocation: appTabs.first.path,
    refreshListenable: signedIn,
    redirect: (context, state) => authRedirect(
      signedIn: signedIn.value,
      location: state.matchedLocation,
      signInPath: AppRoutes.signInAs,
      homePath: appTabs.first.path,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.signInAs,
        builder: (context, state) => const SignInAsScreen(),
      ),
      StatefulShellRoute(
        builder: (context, state, shell) => AppShell(shell: shell),
        navigatorContainerBuilder: (context, shell, children) =>
            TabCrossfade(index: shell.currentIndex, children: children),
        branches: [
          for (final tab in appTabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => tab.root(context),
                ),
              ],
            ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    signedIn.dispose();
  });
  return router;
});
