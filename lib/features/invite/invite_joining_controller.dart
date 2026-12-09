import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/route_gate.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/setup/setup_stage.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_failure.dart';
import '../crew/crew_providers.dart';
import '../crew/crew_repository.dart';
import 'pending_invite.dart';

/// How the joining place stands: using the invite, or it couldn't be
/// reached and Try again is offered.
enum InviteJoiningState { joining, unreachable }

/// The joining place's state (Sprint 13): uses the pending invite through
/// the crew repository, as Join or start's code does.
///
/// Getting in tells the setup gate, which moves the person on to Home (a
/// fade, Motion 23), and forgets the invite. An invite that is gone sends
/// them back to it, where it shows as expired; too many wrong codes, to
/// Join or start a group. No profile after all: the gate looks again and
/// the router takes them to Your profile, the invite kept.
class InviteJoiningController extends Notifier<InviteJoiningState> {
  @override
  InviteJoiningState build() => InviteJoiningState.joining;

  bool _sending = false;

  /// Uses the pending invite. Returns where to go next, when the router
  /// won't take the person there by itself; otherwise null. Tried again,
  /// it stays [InviteJoiningState.unreachable] while it works, as the
  /// error state's button shows.
  Future<String?> join() async {
    final code = ref.read(pendingInviteProvider);
    if (_sending || code == null) return null;
    _sending = true;
    // Read before the wait: the place may go meanwhile, and a group the
    // person got into still has to reach the gate.
    final gate = ref.read(setupGateProvider.notifier);
    final crew = ref.read(crewRepositoryProvider);
    final pending = ref.read(pendingInviteProvider.notifier);
    final personId = ref.read(currentPersonProvider)?.id;
    try {
      final groupId = await crew
          .joinGroup(code)
          .timeout(LoadingTiming.giveUpAfter);
      _entered(gate, pending, groupId);
      return null;
    } on CrewFailure catch (failure) {
      return switch (failure.problem) {
        CrewProblem.codeExpired ||
        CrewProblem.codeNotFound => _leave(pending, AppRoutes.inviteLink(code)),
        CrewProblem.tooManyCodeTries => _leave(pending, AppRoutes.join),
        CrewProblem.alreadyInGroup =>
          await _inAGroupAfterAll(gate, crew, pending, personId)
              ? null
              : _unreachable(),
        CrewProblem.noProfile =>
          await _sentToProfile(gate) ? null : _unreachable(),
        _ => _unreachable(),
      };
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      return _unreachable();
    } finally {
      _sending = false;
    }
  }

  /// In: the gate moves the person on, and only then is the invite
  /// forgotten, so the router never sees them with no group and no invite.
  void _entered(SetupGate gate, PendingInvite pending, String groupId) {
    gate.groupEntered(groupId);
    unawaited(pending.clear());
  }

  /// Forgets the invite and returns [place]. The router hears it has gone
  /// before the screen goes there, so [place] isn't turned back here.
  String? _leave(PendingInvite pending, String place) {
    unawaited(pending.clear());
    if (!ref.mounted) return null;
    ref.read(routeGateProvider);
    return place;
  }

  /// Already in a group (RD003): perhaps an earlier try got in after the
  /// app stopped waiting, or they joined on another phone. When their
  /// group turns up, the gate hears of it as if this try had worked.
  Future<bool> _inAGroupAfterAll(
    SetupGate gate,
    CrewRepository crew,
    PendingInvite pending,
    String? personId,
  ) async {
    if (personId == null) return false;
    try {
      final groupIds = await crew
          .myGroupIds(personId)
          .timeout(LoadingTiming.giveUpAfter);
      if (groupIds.isEmpty) return false;
      // The one joined last is the one this try got into.
      final groupId = groupIds.last;
      _entered(gate, pending, groupId);
      return true;
    } on Exception {
      return false;
    }
  }

  /// No profile (RD002). The gate looks again, and with no profile in fact
  /// the router takes the person to Your profile to save one.
  Future<bool> _sentToProfile(SetupGate gate) async {
    await gate.retry();
    return !ref.mounted ||
        ref.read(setupStageProvider) == SetupStage.needsProfile;
  }

  String? _unreachable() {
    if (ref.mounted) state = InviteJoiningState.unreachable;
    return null;
  }
}

/// The joining place's state, fresh each time it opens.
final inviteJoiningProvider =
    NotifierProvider.autoDispose<InviteJoiningController, InviteJoiningState>(
      InviteJoiningController.new,
    );
