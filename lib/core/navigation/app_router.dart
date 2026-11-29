import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/event_form/edit_event_screen.dart';
import '../../features/event_form/new_event_screen.dart';
import '../../features/join/join_or_start_screen.dart';
import '../../features/profile/your_profile_screen.dart';
import '../auth/stand_in/sign_in_as_screen.dart';
import '../setup/setup_gate.dart';
import '../setup/setup_screen.dart';
import '../setup/setup_stage.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import 'app_tabs.dart';
import 'auth_redirect.dart';
import 'fade_page.dart';
import 'push_page.dart';
import 'rise_page.dart';
import 'setup_redirect.dart';

/// The places the setup gate sends a signed-in person.
const _setupPlaces = SetupPlaces(
  waiting: AppRoutes.setup,
  profile: AppRoutes.profile,
  join: AppRoutes.join,
  joinAfterProfile: AppRoutes.joinAfterProfile,
  home: AppRoutes.home,
);

/// The app's routes: "Sign in as" while signed out; then Your profile and
/// Join or start a group until the person has both, outside the tabs; then
/// the tabs. It follows sign-in, sign-out and the setup gate on its own.
final routerProvider = Provider<GoRouter>((ref) {
  final stage = ValueNotifier(SetupStage.signedOut);
  ref.listen(
    setupStageProvider,
    (_, next) => stage.value = next,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: appTabs.first.path,
    refreshListenable: stage,
    redirect: (context, state) {
      final location = state.matchedLocation;
      return authRedirect(
            signedIn: stage.value != SetupStage.signedOut,
            location: location,
            signInPath: AppRoutes.signInAs,
            homePath: appTabs.first.path,
          ) ??
          setupRedirect(
            stage: stage.value,
            location: location,
            places: _setupPlaces,
          );
    },
    routes: [
      GoRoute(
        path: AppRoutes.signInAs,
        pageBuilder: (context, state) =>
            pushPage(state, const SignInAsScreen()),
      ),
      GoRoute(
        path: AppRoutes.setup,
        pageBuilder: (context, state) => fadePage(state, const SetupScreen()),
      ),
      GoRoute(
        path: AppRoutes.profile,
        pageBuilder: (context, state) =>
            fadePage(state, const YourProfileScreen()),
        routes: [
          // Continue pushes Join over Your profile (Motion 10).
          GoRoute(
            path: AppRoutes.joinSegment,
            pageBuilder: (context, state) =>
                pushPage(state, const JoinOrStartScreen()),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.join,
        pageBuilder: (context, state) =>
            fadePage(state, const JoinOrStartScreen()),
      ),
      // Create and Edit rise over the tab they were opened from, with no
      // tab bar (set 3's build notes), as a form opened with Cancel does.
      GoRoute(
        path: AppRoutes.newEvent,
        pageBuilder: (context, state) =>
            risePage(state, const NewEventScreen()),
      ),
      GoRoute(
        path: AppRoutes.editEventPattern,
        pageBuilder: (context, state) => risePage(
          state,
          EditEventScreen(
            eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
          ),
        ),
      ),
      StatefulShellRoute(
        pageBuilder: (context, state, shell) =>
            fadePage(state, AppShell(shell: shell)),
        navigatorContainerBuilder: (context, shell, children) =>
            TabCrossfade(index: shell.currentIndex, children: children),
        branches: [
          for (final tab in appTabs)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: tab.path,
                  builder: (context, state) => tab.root(context),
                  routes: tab.routes,
                ),
              ],
            ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    stage.dispose();
  });
  return router;
});
