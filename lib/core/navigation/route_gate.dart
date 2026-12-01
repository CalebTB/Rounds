import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_lapse.dart';
import '../setup/notify_ask.dart';
import '../setup/setup_gate.dart';
import '../setup/setup_stage.dart';
import 'sign_in_landing.dart';

/// Everything the router follows, as one value: where the session stands
/// (`sessionStateProvider`, never the person and the lapse apart; its
/// comment says why), where the signed-in person stands in setup, whether
/// a sign-in is still landing, and whether Allow notifications is still to
/// be shown on this phone.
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
  });

  final SessionState session;
  final SetupStage stage;
  final bool landing;
  final NotifyAsk notify;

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
      other.notify == notify;

  @override
  int get hashCode => Object.hash(session, stage, landing, notify);

  @override
  String toString() =>
      'RouteGate(${session.name}, ${stage.name}, landing: $landing, '
      'notify: ${notify.name})';
}

/// Allow notifications is looked up as soon as someone is signed in, so it
/// is known by the time they are set up.
final routeGateProvider = Provider<RouteGate>((ref) {
  final stage = ref.watch(setupStageProvider);
  return RouteGate(
    session: ref.watch(sessionStateProvider),
    stage: stage,
    landing: ref.watch(signInLandingProvider),
    notify: stage == SetupStage.signedOut
        ? NotifyAsk.unknown
        : ref.watch(notifyAskProvider),
  );
});
