import 'dart:async';

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/circles/circle_form_screen.dart';
import '../../features/event_form/edit_event_screen.dart';
import '../../features/event_form/event_from_crew_chat.dart';
import '../../features/event_form/event_from_message.dart';
import '../../features/event_form/new_event_screen.dart';
import '../../features/events/event_copy.dart';
import '../../features/expense_form/expense_form_screen.dart';
import '../../features/headcount/event_from_headcount.dart';
import '../../features/invite/invite_joining_screen.dart';
import '../../features/invite/invite_link_screen.dart';
import '../../features/join/group_add_screen.dart';
import '../../features/join/join_or_start_screen.dart';
import '../../features/one_offs/claim/follow_event_link.dart';
import '../../features/one_offs/claim/guest_claim_screen.dart';
import '../../features/one_offs/claim/web_answers_code_screen.dart';
import '../../features/one_offs/claim/web_answers_email_screen.dart';
import '../../features/one_offs/round/make_round_screen.dart';
import '../../features/notify/notify_screen.dart';
import '../../features/pay_links/pay_links_screen.dart';
import '../../features/photos/collage/collage_route.dart';
import '../../features/photos/viewer/photo_viewer_route.dart';
import '../../features/plus/buy/buy_screen.dart';
import '../../features/search/search_route.dart';
import '../../features/poll_form/poll_from_crew_chat.dart';
import '../../features/poll_form/poll_from_message.dart';
import '../../features/poll_form/start_poll_screen.dart';
import '../../features/profile/your_profile_screen.dart';
import '../../features/sign_in/code_screen.dart';
import '../../features/sign_in/code_sent.dart';
import '../../features/sign_in/email_screen.dart';
import '../../features/sign_in/sign_in_kind.dart';
import '../../features/sign_in/sign_in_link.dart';
import '../../features/sign_in/signed_out_screen.dart';
import '../../features/sign_in/welcome_screen.dart';
import '../../features/split/came_person.dart';
import '../../features/split/split_from_message.dart';
import '../../features/split/split_screen.dart';
import '../../features/system/no_connection_screen.dart';
import '../../features/system/update_required_screen.dart';
import '../../features/you/edit_profile_screen.dart';
import '../auth/auth_providers.dart';
import '../auth/session_lapse.dart';
import '../auth/stand_in/sign_in_as_screen.dart';
import '../launch/brought_back.dart';
import '../links/event_links.dart';
import '../links/incoming_links.dart';
import '../links/invite_links.dart';
import '../links/link_providers.dart';
import '../links/sign_in_links.dart';
import '../setup/setup_screen.dart';
import '../setup/setup_stage.dart';
import '../theme/theme.dart';
import '../widgets/widgets.dart';
import 'app_routes.dart';
import 'app_shell.dart';
import 'app_tabs.dart';
import 'auth_redirect.dart';
import 'fade_page.dart';
import 'launch_redirect.dart';
import 'one_off_redirect.dart';
import 'one_off_tabs.dart';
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
  joining: AppRoutes.inviteJoining,
  notify: AppRoutes.notify,
  home: AppRoutes.home,
);

/// The app's routes: first, No connection or Update required when the
/// launch's checks stop the start (Sprint 15); then Welcome and the
/// sign-in screens while signed out,
/// "You've been signed out" after a lapse; then Your profile, Pay links and
/// Join or start a group until the person has a profile and a group,
/// outside the tabs; then Allow
/// notifications, once per phone; then the tabs. It follows sign-in, sign-out, the lapse and the setup gate on its
/// own, through one value (`routeGateProvider`).
///
/// An invite link that opens the app, at a cold start or later, goes to
/// its invite (Sprint 13); the gate then says whether it can stay. The
/// sign-in email's link signs in (decision 28), and the gate moves on.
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
      // The connection and the version come before sign-in (Sprint 15).
      final launch = launchRedirect(launch: now.launch, location: location);
      if (launch != null || isLaunchStop(location)) return launch;
      final auth = authRedirect(
        session: now.session,
        location: location,
        homePath: appTabs.first.path,
        signInAsOffered: signInAs,
        landing: now.landing,
      );
      // Before sign-in, or while a sign-in lands, the setup gate waits.
      if (auth != null || AppRoutes.beforeSignIn(location)) return auth;
      final setup = setupRedirect(
        stage: now.stage,
        location: location,
        places: _setupPlaces,
        notify: now.notify,
        pendingInvite: now.pendingInvite,
        claimPending: now.claimPending,
      );
      if (now.stage != SetupStage.ready) return setup;
      // A group's tabs or a one-off's, whichever is picked (Sprint 17).
      return oneOffRedirect(
            inOneOff: now.oneOffId != null,
            location: setup ?? location,
          ) ??
          setup;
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
      // An invite link fades in as Welcome does; Join's sheet pushes the
      // email over it, and Send code Check your email over that (Sprint 13).
      GoRoute(
        path: AppRoutes.inviteLinkPattern,
        pageBuilder: (context, state) =>
            fadePage(state, InviteLinkScreen(code: _inviteCode(state))),
        routes: [
          GoRoute(
            path: AppRoutes.inviteEmailSegment,
            pageBuilder: (context, state) => pushPage(
              state,
              EmailScreen(
                kind: SignInKind.signIn,
                inviteCode: _inviteCode(state),
              ),
            ),
            routes: [_codeRoute()],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.inviteJoining,
        pageBuilder: (context, state) =>
            fadePage(state, const InviteJoiningScreen()),
      ),
      GoRoute(
        path: AppRoutes.signedOut,
        pageBuilder: (context, state) =>
            fadePage(state, const SignedOutScreen()),
      ),
      GoRoute(
        path: AppRoutes.noConnection,
        pageBuilder: (context, state) =>
            fadePage(state, const NoConnectionScreen()),
      ),
      GoRoute(
        path: AppRoutes.updateRequired,
        pageBuilder: (context, state) =>
            fadePage(state, const UpdateRequiredScreen()),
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
      GoRoute(
        path: AppRoutes.groupAdd,
        pageBuilder: (context, state) =>
            risePage(state, const GroupAddScreen()),
      ),
      // A guest link with its token is claimed here (Sprint 17).
      GoRoute(
        path: AppRoutes.guestClaiming,
        pageBuilder: (context, state) =>
            fadePage(state, const GuestClaimScreen()),
      ),
      // "Answered an invite on the web?" is pushed over Your profile, with
      // no tab bar, as Sign in's email and code are (Sprint 18).
      GoRoute(
        path: AppRoutes.webAnswers,
        pageBuilder: (context, state) =>
            pushPage(state, const WebAnswersEmailScreen()),
        routes: [
          GoRoute(
            path: AppRoutes.codeSegment,
            pageBuilder: (context, state) => pushPage(
              state,
              WebAnswersCodeScreen(
                email: state.uri.queryParameters[AppRoutes.emailQuery] ?? '',
              ),
            ),
          ),
        ],
      ),
      // Make it a round's New group rises over a finished one-off
      // (Sprint 17).
      GoRoute(
        path: AppRoutes.makeRoundPattern,
        pageBuilder: (context, state) => risePage(
          state,
          MakeRoundScreen(
            eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
          ),
        ),
      ),
      // Allow notifications fades in after the last setup step, and the
      // tabs fade in over it once it is answered (Motion 23 plays then).
      GoRoute(
        path: AppRoutes.notify,
        pageBuilder: (context, state) => fadePage(state, const NotifyScreen()),
      ),
      // Create and Edit rise over the tab they were opened from, with no
      // tab bar (set 3's build notes), as a form opened with Cancel does.
      // Do it again passes the past event's copy along (Sprint 5); New
      // event for a circle names it in `?circle=` (Sprint 16.5); Make it
      // an event passes its headcount (Chat piece 2), Make an event its
      // chat message (Chat piece 4), and the crew chat's + its group.
      GoRoute(
        path: AppRoutes.newEvent,
        pageBuilder: (context, state) => risePage(
          state,
          NewEventScreen(
            copyOf: switch (state.extra) {
              final EventCopy copy => copy,
              _ => null,
            },
            circleId: state.uri.queryParameters['circle'],
            fromHeadcount: switch (state.extra) {
              final EventFromHeadcount headcount => headcount,
              _ => null,
            },
            fromMessage: switch (state.extra) {
              final EventFromMessage message => message,
              _ => null,
            },
            fromCrewChat: switch (state.extra) {
              final EventFromCrewChat crewChat => crewChat,
              _ => null,
            },
          ),
        ),
      ),
      // New circle and Edit circle rise over Crew with no tab bar, as
      // Create does (Sprint 16.5).
      GoRoute(
        path: AppRoutes.newCircle,
        pageBuilder: (context, state) =>
            risePage(state, const CircleFormScreen()),
      ),
      GoRoute(
        path: AppRoutes.editCirclePattern,
        pageBuilder: (context, state) => risePage(
          state,
          CircleFormScreen(
            circleId: state.pathParameters[AppRoutes.circleIdParameter],
          ),
        ),
      ),
      // Start a poll rises as Create does, with no tab bar ("The poll form
      // hides the tab bar", Sprint 7). Start a date poll passes its chat
      // message (Chat piece 4), or from the crew chat's + its group.
      GoRoute(
        path: AppRoutes.newPoll,
        pageBuilder: (context, state) => risePage(
          state,
          StartPollScreen(
            fromMessage: switch (state.extra) {
              final PollFromMessage message => message,
              _ => null,
            },
            fromCrewChat: switch (state.extra) {
              final PollFromCrewChat crewChat => crewChat,
              _ => null,
            },
          ),
        ),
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
      // Split the cost rises as Add expense does (money-1, Motion 10). Who
      // came comes with the push; a total and a note may come in the query.
      // Split it passes its chat message and its people (Chat piece 4).
      GoRoute(
        path: AppRoutes.splitPattern,
        pageBuilder: (context, state) => risePage(
          state,
          SplitScreen(
            eventId: state.pathParameters[AppRoutes.eventIdParameter]!,
            amountCents: int.tryParse(
              state.uri.queryParameters[AppRoutes.amountQuery] ?? '',
            ),
            note: state.uri.queryParameters[AppRoutes.noteQuery],
            came: switch (state.extra) {
              final List<CamePerson> came => came,
              _ => null,
            },
            fromMessage: switch (state.extra) {
              final SplitFromMessage message => message,
              _ => null,
            },
          ),
        ),
      ),
      // One photo opens over everything (photos-1), and Collage rises as a
      // form does (photos-2).
      photoViewerRoute(),
      collageRoute(),
      // Buy Rounds+ rises over the tabs, for one group, on Settle (Motion
      // 66; plus-1). What opens it from a screen with toasts of its own,
      // such as a crew chat, passes them along.
      GoRoute(
        path: AppRoutes.plusBuyPattern,
        pageBuilder: (context, state) => risePage(
          state,
          BuyScreen(
            groupId: state.pathParameters[AppRoutes.groupIdParameter]!,
            toasts: switch (state.extra) {
              final ToastController toasts => toasts,
              _ => null,
            },
          ),
          curve: AppEasing.easeSettle,
        ),
      ),
      // Search covers the tabs, and a result's page opens over it
      // (search-1).
      searchRoute(root),
      _tabsShell(appTabs, root),
      // Inside a one-off: its own tabs (Sprint 17).
      _tabsShell(oneOffTabs, root, oneOff: true),
    ],
  );

  final stopLinks = _followLinks(
    ref.read(incomingLinksProvider),
    router,
    broughtBack: () => ref.read(broughtBackProvider).mark(),
    signIn: (tokenHash) =>
        unawaited(ref.read(signInLinkProvider.notifier).follow(tokenHash)),
    eventLink: (tap) => unawaited(followEventLink(ref, router, tap)),
  );
  ref.onDispose(() {
    stopLinks();
    router.dispose();
    gate.dispose();
  });
  return router;
});

/// The tabs' shell for [tabs]: a group's, or, with [oneOff], a one-off's,
/// whose tabs go back to their roots when another one-off is picked.
StatefulShellRoute _tabsShell(
  List<AppTab> tabs,
  GlobalKey<NavigatorState> root, {
  bool oneOff = false,
}) => StatefulShellRoute(
  pageBuilder: (context, state, shell) =>
      fadePage(state, AppShell(shell: shell, tabs: tabs, oneOff: oneOff)),
  navigatorContainerBuilder: (context, shell, children) =>
      TabCrossfade(index: shell.currentIndex, children: children),
  branches: [
    for (final tab in tabs)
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
);

/// The invite code in [state]'s path, upper case as `InviteLinks.codeIn`
/// reads it.
String _inviteCode(GoRouterState state) =>
    state.pathParameters[AppRoutes.inviteCodeParameter]!.toUpperCase();

/// Follows each link that opens the app: the one that started it, once,
/// and each after. An invite link goes to its invite; a guest link to
/// [eventLink] (Sprint 17); the sign-in email's link goes to [signIn] with
/// its token hash. Any other is left alone. Call what it returns when the
/// router goes.
void Function() _followLinks(
  IncomingLinks links,
  GoRouter router, {
  required void Function(String tokenHash) signIn,
  required void Function() broughtBack,
  required void Function(EventLinkTap tap) eventLink,
}) {
  var open = true;
  void follow(Uri? link) {
    if (!open || link == null) return;
    final code = InviteLinks.codeIn(link);
    if (code != null) return router.go(AppRoutes.inviteLink(code));
    final guest = EventLinks.read(link);
    if (guest != null) return eventLink(guest);
    final tokenHash = SignInLinks.tokenHashIn(link);
    if (tokenHash != null) signIn(tokenHash);
  }

  // A link that can't be read is no link: the app opens where it would.
  unawaited(links.initial().then(follow, onError: (Object _) {}));
  final later = links.later.listen((link) {
    // A link from outside brings the app back with no load-in.
    broughtBack();
    follow(link);
  }, onError: (Object _) {});
  return () {
    open = false;
    unawaited(later.cancel());
  };
}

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
