import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_lapse.dart';
import '../setup/setup_gate.dart';
import '../setup/setup_stage.dart';
import 'sign_in_landing.dart';

/// Everything the router follows, as one value: where the session stands
/// (`sessionStateProvider`, never the person and the lapse apart; its
/// comment says why), where the signed-in person stands in setup, and
/// whether a sign-in is still landing.
///
/// Read as one, the three can't be a change apart: each is rebuilt from
/// the same person before this is.
@immutable
class RouteGate {
  const RouteGate({
    required this.session,
    required this.stage,
    this.landing = false,
  });

  final SessionState session;
  final SetupStage stage;
  final bool landing;

  @override
  bool operator ==(Object other) =>
      other is RouteGate &&
      other.session == session &&
      other.stage == stage &&
      other.landing == landing;

  @override
  int get hashCode => Object.hash(session, stage, landing);

  @override
  String toString() =>
      'RouteGate(${session.name}, ${stage.name}, landing: $landing)';
}

final routeGateProvider = Provider<RouteGate>(
  (ref) => RouteGate(
    session: ref.watch(sessionStateProvider),
    stage: ref.watch(setupStageProvider),
    landing: ref.watch(signInLandingProvider),
  ),
);
