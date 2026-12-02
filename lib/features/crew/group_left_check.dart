import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import 'crew_failure.dart';
import 'crew_providers.dart';

/// Finds out whether the signed-in person is still in the group the phone
/// shows, and when they aren't, removed on another phone, tells the setup
/// gate (`SetupGate.groupLeft`), which sends them to Join or start a group
/// with no message (Sprint 8, Caleb: live removal).
///
/// It asks the server for their group again (`CrewRepository.myGroupId`):
/// none now, or another one, means out of this one. A check that can't
/// reach the server changes nothing; the next one will tell. A check asked
/// for while one runs runs once more after it, so a change in between is
/// never missed.
class GroupLeftCheck {
  GroupLeftCheck(this._ref);

  final Ref _ref;
  bool _running = false;
  bool _again = false;

  /// Checks now, or once more after the check that is running.
  Future<void> run() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      do {
        _again = false;
        await _checkOnce();
      } while (_again);
    } finally {
      _running = false;
    }
  }

  Future<void> _checkOnce() async {
    final personId = _ref.read(currentPersonProvider)?.id;
    final shown = _ref.read(currentGroupIdProvider);
    if (personId == null || shown == null) return;
    final String? now;
    try {
      now = await _ref.read(crewRepositoryProvider).myGroupId(personId);
    } catch (_) {
      return;
    }
    if (now == shown) return;
    // Someone else signed in, or the group changed, while it asked.
    if (_ref.read(currentPersonProvider)?.id != personId ||
        _ref.read(currentGroupIdProvider) != shown) {
      return;
    }
    _ref.read(setupGateProvider.notifier).groupLeft();
  }
}

/// The app's one [GroupLeftCheck].
final groupLeftCheckProvider = Provider<GroupLeftCheck>(GroupLeftCheck.new);

/// Hears changes to a person's own memberships live, by their id, while
/// something watches it (`LiveMembership`, inside `WhileShown`): each one
/// runs the [GroupLeftCheck]. Let go, it stops listening.
final liveMembershipProvider = Provider.autoDispose.family<void, String>((
  ref,
  personId,
) {
  final check = ref.watch(groupLeftCheckProvider);
  final changes = ref
      .watch(crewRepositoryProvider)
      .membershipChanges(personId)
      .listen((_) => check.run());
  ref.onDispose(changes.cancel);
});

/// For a screen that reads the group: when the read is refused because the
/// person isn't a member of it (`CrewProblem.notAMember`), runs the
/// [GroupLeftCheck], so a phone that was offline while they were removed
/// leaves too. Call it from the screen's build.
void checkGroupLeftOnRefusal(WidgetRef ref, String groupId) {
  ref.listen(crewGroupProvider(groupId), (_, next) {
    if (next.error case CrewFailure(problem: CrewProblem.notAMember)) {
      ref.read(groupLeftCheckProvider).run();
    }
  });
}
