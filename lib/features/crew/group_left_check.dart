import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import 'crew_failure.dart';
import 'crew_providers.dart';

/// Finds out whether the signed-in person's groups are still the ones the
/// phone knows, and when they aren't, removed on another phone or a group
/// joined there, tells the setup gate (`SetupGate.groupsFound`). Out of the
/// group on screen, the first that remains is shown, or with none left Join
/// or start a group, with no message (Sprint 8, Caleb: live removal;
/// several groups since Sprint 16).
///
/// It asks the server for their groups again
/// (`CrewRepository.myGroupIds`). A check that can't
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
    final known = _knownGroups();
    if (personId == null || known == null) return;
    final List<String> now;
    try {
      now = await _ref.read(crewRepositoryProvider).myGroupIds(personId);
    } catch (_) {
      return;
    }
    if (listEquals(now, known)) return;
    // Someone else signed in, or the groups changed, while it asked.
    if (_ref.read(currentPersonProvider)?.id != personId ||
        !listEquals(_knownGroups(), known)) {
      return;
    }
    _ref.read(setupGateProvider.notifier).groupsFound(now);
  }

  /// The groups the gate knows the person is in, or null while they are in
  /// none, as then there is nothing to be removed from.
  List<String>? _knownGroups() {
    if (_ref.read(currentGroupIdProvider) == null) return null;
    return _ref.read(setupGateProvider).value?.groupIds;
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
