import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/event_form/edit_event_screen.dart';
import '../../features/event_form/new_event_screen.dart';
import '../../features/events/event_copy.dart';
import '../../features/expense_form/expense_form_screen.dart';
import '../../features/join/join_or_start_screen.dart';
import '../../features/notify/notify_screen.dart';
import '../../features/pay_links/pay_links_screen.dart';
import '../../features/poll_form/start_poll_screen.dart';
import '../../features/profile/your_profile_screen.dart';
import '../../features/sign_in/code_screen.dart';
import '../../features/sign_in/code_sent.dart';
import '../../features/sign_in/email_screen.dart';
import '../../features/sign_in/sign_in_kind.dart';
import '../../features/sign_in/signed_out_screen.dart';
import '../../features/sign_in/welcome_screen.dart';
import '../../features/you/edit_profile_screen.dart';
import '../auth/auth_providers.dart';
import '../auth/session_lapse.dart';
import '../auth/stand_in/sign_in_as_screen.dart';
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
import 'route_gate.dart';
import 'setup_redirect.dart';

/// The places the setup gate sends a signed-in person.
const _setupPlaces = SetupPlaces(
  waiting: AppRoutes.setup,
  profile: AppRoutes.profile,
  join: AppRoutes.join,
  payLinks: AppRoutes.payLinksAfterProfile,
  joinAfterProfile: AppRoutes.joinAfterProfile,
  notify: AppRoutes.notify,
  home: AppRoutes.home,
);

/// The app's routes: Welcome and the sign-in screens while signed out,
/// "You've been signed out" after a lapse; then Your profile, Pay links and
/// Join or start a group until the person has a profile and a group,
/// outside the tabs; then Allow
/// notifications, once per phone; then the tabs. It follows sign-in, sign-out, the lapse and the setup gate on its
/// own, through one value (`routeGateProvider`).
///
/// "Sign in as" is a route only in development and profile builds
/// (decision 11): `kReleaseMode` is a constant, so a release build keeps
/// neither the route nor the screen.
final routerProvider = Provider<GoRouter>((ref) {
  final gate = ValueNotifier(
    const RouteGate(
      session: SessionState.signedOut,
      stage: SetupStage.signedOut,
    ),
  );
  ref.listen(
    routeGateProvider,
    (_, next) => gate.value = next,
    fireImmediately: true,
  );
  final signInAs = !kReleaseMode && ref.read(signInAsOfferedProvider);
  // This router's own root navigator, for the screens that cover the tabs'
  // bar (`AppTab.coveringRoutes`). One per router: several phones' apps
  // share a test.
  final root = GlobalKey<NavigatorState>(debugLabel: 'root');

  final router = GoRouter(
    navigatorKey: root,
    initialLocation: appTabs.first.path,
    refreshListenable: gate,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final now = gate.value;
      final auth = authRedirect(
        session: now.session,
        location: location,
        homePath: appTabs.first.path,
        signInAsOffered: signInAs,
        landing: now.landing,
      );
      // Before sign-in, or while a sign-in lands, the setup gate waits.
      if (auth != null || AppRoutes.beforeSignIn(location)) return auth;
      return setupRedirect(
        stage: now.stage,
        location: location,
        places: _setupPlaces,
        notify: now.notify,
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        pageBuilder: (context, state) => fadePage(state, const WelcomeScreen()),
        routes: [
          // Continue with email and Log in push their screen over Welcome,
          // and Send code pushes Check your email over that (Motion 10).
          GoRoute(
            path: AppRoutes.signInSegment,
            pageBuilder: (context, state) =>
                pushPage(state, const EmailScreen(kind: SignInKind.signIn)),
            routes: [_codeRoute()],
          ),
          GoRoute(
            path: AppRoutes.logInSegment,
            pageBuilder: (context, state) =>
                pushPage(state, const EmailScreen(kind: SignInKind.logIn)),
            routes: [_codeRoute()],
          ),
          if (signInAs)
            GoRoute(
              path: AppRoutes.signInAsSegment,
              pageBuilder: (context, state) =>
                  pushPage(state, const SignInAsScreen()),
            ),
        ],
      ),
      GoRoute(
        path: AppRoutes.signedOut,
        pageBuilder: (context, state) =>
            fadePage(state, const SignedOutScreen()),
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
          // Continue pushes Pay links over Your profile, and its Skip and
          // Continue push Join over that (Motion 10; Sprint 10).
          GoRoute(
            path: AppRoutes.payLinksSegment,
            pageBuilder: (context, state) =>
                pushPage(state, const PayLinksScreen()),
            routes: [
              GoRoute(
                path: AppRoutes.joinSegment,
                pageBuilder: (context, state) =>
                    pushPage(state, const JoinOrStartScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.join,
        pageBuilder: (context, state) =>
            fadePage(state, const JoinOrStartScreen()),
      ),
      // Allow notifications fades in after the last setup step, and the
      // tabs fade in over it once it is answered (Motion 23 plays then).
      GoRoute(
        path: AppRoutes.notify,
        pageBuilder: (context, state) => fadePage(state, const NotifyScreen()),
      ),
      // Create and Edit rise over the tab they were opened from, with no
      // tab bar (set 3's build notes), as a form opened with Cancel does.
      // Do it again passes the past event's copy along (Sprint 5).
      GoRoute(
        path: AppRoutes.newEvent,
        pageBuilder: (context, state) => risePage(
          state,
          NewEventScreen(
            copyOf: switch (state.extra) {
              final EventCopy copy => copy,
              _ => null,
            },
          ),
        ),
      ),
      // Start a poll rises as Create does, with no tab bar ("The poll form
      // hides the tab bar", Sprint 7).
      GoRoute(
        path: AppRoutes.newPoll,
        pageBuilder: (context, state) =>
            risePage(state, const StartPollScreen()),
      ),
      // Edit profile rises over Your profile with no tab bar, as Create
      // does (Sprint 11).
      GoRoute(
        path: AppRoutes.editProfile,
        pageBuilder: (context, state) =>
            risePage(state, const EditProfileScreen()),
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
      // Add expense rises over the tab it was opened from, with no tab bar
      // ("Add expense is a form with the tab bar hidden", Sprint 10).
      // Opened from an event, the event's id comes in the query.
      GoRoute(
        path: AppRoutes.newExpensePattern,
        pageBuilder: (context, state) => risePage(
          state,
          ExpenseFormScreen(
            eventId: state.uri.queryParameters[AppRoutes.eventQuery],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.editExpensePattern,
        pageBuilder: (context, state) => risePage(
          state,
          ExpenseFormScreen(
            expenseId: state.pathParameters[AppRoutes.expenseIdParameter]!,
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
                  routes: [...tab.routes, ...tab.coveringRoutes(root)],
                ),
              ],
            ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    gate.dispose();
  });
  return router;
});

/// Check your email, under Sign in or Log in. The address and when its
/// code went come in the query (`CodeSent.query`); without them it goes
/// back to the email.
GoRoute _codeRoute() => GoRoute(
  path: AppRoutes.codeSegment,
  redirect: (context, state) {
    if (CodeSent.fromQuery(state.uri.queryParameters) != null) return null;
    final location = state.matchedLocation;
    return location.substring(0, location.lastIndexOf('/'));
  },
  pageBuilder: (context, state) => pushPage(
    state,
    CodeScreen(sent: CodeSent.fromQuery(state.uri.queryParameters)!),
  ),
);
