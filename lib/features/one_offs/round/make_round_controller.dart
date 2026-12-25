import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/setup/setup_gate.dart';
import '../../../core/theme/timing.dart';
import '../one_offs_failure.dart';
import '../one_offs_providers.dart';

/// Where Start the group stands (V2RoundGroup).
@immutable
class RoundStart {
  const RoundStart.ready() : groupId = null, working = false, problem = null;

  const RoundStart.working() : groupId = null, working = true, problem = null;

  const RoundStart.started(String this.groupId)
    : working = false,
      problem = null;

  const RoundStart.failed(OneOffsProblem this.problem)
    : groupId = null,
      working = false;

  /// The new group, once it is made.
  final String? groupId;
  final bool working;

  /// Why it wasn't made, the last time Start the group was tapped.
  final OneOffsProblem? problem;

  bool get started => groupId != null;
}

/// Make it a round's New group (Sprint 17): makes the group from the
/// one-off with event [eventId] (`make_round`), and once it is made the
/// app is in it (`SetupGate.groupEntered`), with the one-off gone from
/// the selector: the event is the group's now.
class MakeRoundController extends Notifier<RoundStart> {
  MakeRoundController(this.eventId);

  final String eventId;

  @override
  RoundStart build() => const RoundStart.ready();

  /// Makes the group named [name]. Does nothing while one is being made,
  /// or once it is.
  Future<void> start(String name) async {
    if (state.working || state.started) return;
    state = const RoundStart.working();
    final repository = ref.read(oneOffsRepositoryProvider);
    final gate = ref.read(setupGateProvider.notifier);
    try {
      final groupId = await repository
          .makeRound(eventId: eventId, groupName: name.trim())
          .timeout(LoadingTiming.giveUpAfter);
      gate.groupEntered(groupId);
      if (ref.mounted) state = RoundStart.started(groupId);
    } on OneOffsFailure catch (failure) {
      if (ref.mounted) state = RoundStart.failed(failure.problem);
    } on Exception {
      if (ref.mounted) {
        state = const RoundStart.failed(OneOffsProblem.unreachable);
      }
    }
  }
}

/// New group's state, by the one-off's event id, fresh each time it opens.
final makeRoundProvider = NotifierProvider.autoDispose
    .family<MakeRoundController, RoundStart, String>(MakeRoundController.new);
