import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_failure.dart';
import '../crew/crew_providers.dart';
import 'invite_providers.dart';
import 'seen_invite.dart';

/// Where "Join `<group>`" stands on an invite opened by someone already in a
/// group (V2InviteJoin).
enum InviteAddState { idle, joining, unreachable }

/// Adds the invite's group to the signed-in person's groups, keeping the
/// others (Sprint 16): `join_group` with the link's code, then the setup
/// gate enters and selects it.
class InviteAddController extends Notifier<InviteAddState> {
  @override
  InviteAddState build() => InviteAddState.idle;

  /// Joins with [code]. The group's id once it is entered, or null: an
  /// expired or unknown code reads the invite again, which then says so,
  /// and anything else leaves it [InviteAddState.unreachable].
  Future<String?> join(String code) async {
    if (state == InviteAddState.joining) return null;
    // Read before the wait: a group the person got into still has to reach
    // the gate if the screen goes meanwhile.
    final gate = ref.read(setupGateProvider.notifier);
    final crew = ref.read(crewRepositoryProvider);
    final seen = ref.read(seenInviteProvider.notifier);
    final seenCode = ref.read(seenInviteProvider);
    state = InviteAddState.joining;
    try {
      final groupId = await crew
          .joinGroup(code)
          .timeout(LoadingTiming.giveUpAfter);
      gate.groupEntered(groupId);
      // Joined: Join or start no longer fills it in.
      if (seenCode == code) unawaited(seen.forget());
      if (ref.mounted) state = InviteAddState.idle;
      return groupId;
    } on CrewFailure catch (failure) {
      if (!ref.mounted) return null;
      switch (failure.problem) {
        case CrewProblem.codeExpired || CrewProblem.codeNotFound:
          state = InviteAddState.idle;
          ref.invalidate(invitePreviewProvider(code));
        default:
          state = InviteAddState.unreachable;
      }
      return null;
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      if (ref.mounted) state = InviteAddState.unreachable;
      return null;
    }
  }
}

/// "Join `<group>`" on the invite link screen, while it shows.
final inviteAddProvider =
    NotifierProvider.autoDispose<InviteAddController, InviteAddState>(
      InviteAddController.new,
    );
