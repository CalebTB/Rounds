import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/invite/pending_invite.dart';
import '../../features/invite/seen_invite.dart';
import '../../features/one_offs/claim/pending_guest_claim.dart';
import '../../features/one_offs/claim/web_answers_claim.dart';
import '../auth/session_lapse.dart';
import '../launch/launch_check.dart';
import '../launch/launch_check_notifier.dart';
import '../setup/notify_ask.dart';
import '../setup/setup_gate.dart';
import '../setup/setup_stage.dart';
import 'sign_in_landing.dart';

/// Everything the router follows, as one value: where the session stands
/// (`sessionStateProvider`, never the person and the lapse apart; its
/// comment says why), where the signed-in person stands in setup, whether
/// a sign-in is still landing, whether Allow notifications is still to
/// be shown on this phone, and the invite someone tapped Join on and
/// hasn't got into yet (Sprint 13), and where the launch's connection and
/// version checks stand (Sprint 15).
///
/// Read as one, the three can't be a change apart: each is rebuilt from
/// the same person before this is.
@immutable
class RouteGate {
  const RouteGate({
    required this.session,
    required this.stage,
    this.landing = false,
    this.notify = NotifyAsk.settled,
    this.pendingInvite,
    this.launch = LaunchCheck.clear,
    this.oneOffId,
    this.claimPending = false,
  });

  final SessionState session;
  final SetupStage stage;
  final bool landing;
  final NotifyAsk notify;

  /// The code of the pending invite, or null.
  final String? pendingInvite;

  /// Where the launch's checks stand: read before sign-in.
  final LaunchCheck launch;

  /// The one-off the person is inside, or null in a group (Sprint 17):
  /// which tabs show.
  final String? oneOffId;

  /// Whether a guest link opened in the app waits to be claimed (Sprint
  /// 17): the setup gate sends the person to claim it.
  final bool claimPending;

  /// Whether the person is past every setup place, Allow notifications
  /// included, so the tabs and what opens in them can be reached: where a
  /// tapped push may take them.
  bool get tabsOpen =>
      session == SessionState.signedIn &&
      stage == SetupStage.ready &&
      notify == NotifyAsk.settled;

  @override
  bool operator ==(Object other) =>
      other is RouteGate &&
      other.session == session &&
      other.stage == stage &&
      other.landing == landing &&
      other.notify == notify &&
      other.pendingInvite == pendingInvite &&
      other.launch == launch &&
      other.oneOffId == oneOffId &&
      other.claimPending == claimPending;

  @override
  int get hashCode => Object.hash(
    session,
    stage,
    landing,
    notify,
    pendingInvite,
    launch,
    oneOffId,
    claimPending,
  );

  @override
  String toString() =>
      'RouteGate(${session.name}, ${stage.name}, landing: $landing, '
      'notify: ${notify.name}, pendingInvite: $pendingInvite, '
      'launch: ${launch.name}, oneOff: $oneOffId, claim: $claimPending)';
}

/// Allow notifications is looked up as soon as someone is signed in, so it
/// is known by the time they are set up.
///
/// It also keeps the automatic claim of web answers listening (Sprint 18,
/// `WebAnswersClaim`), which runs once each sign-in as the person lands,
/// and the seen invite (`SeenInvite`), so a sign-out forgets it even when
/// no screen has read it since the app started. Listened to, not watched:
/// what the claim brings reaches the router through the setup gate, and
/// the seen invite is only Join or start's.
final routeGateProvider = Provider<RouteGate>((ref) {
  ref.listen(webAnswersClaimProvider, (_, _) {});
  ref.listen(seenInviteProvider, (_, _) {});
  final stage = ref.watch(setupStageProvider);
  return RouteGate(
    session: ref.watch(sessionStateProvider),
    stage: stage,
    landing: ref.watch(signInLandingProvider),
    notify: stage == SetupStage.signedOut
        ? NotifyAsk.unknown
        : ref.watch(notifyAskProvider),
    pendingInvite: ref.watch(pendingInviteProvider),
    launch: ref.watch(launchCheckProvider),
    oneOffId: ref.watch(currentOneOffIdProvider),
    claimPending: ref.watch(pendingGuestClaimProvider) != null,
  );
});
