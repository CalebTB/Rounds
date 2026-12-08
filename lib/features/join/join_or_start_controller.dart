import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/config/limits_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/setup/setup_stage.dart';
import '../../core/theme/theme.dart';
import '../crew/crew_failure.dart';
import '../crew/crew_providers.dart';
import '../crew/crew_repository.dart';
import '../invite/seen_invite.dart';
import 'join_or_start_form.dart';
import 'join_try.dart';

/// Join or start a group's state: what is typed, and the join or start the
/// main button makes with it, through the crew repository.
///
/// A start or join that works tells the setup gate, which moves the person
/// on to Home (a fade, Motion 23) and arms the first arrival. Until the
/// screen has gone, the button keeps showing that it is working.
class JoinOrStartController extends Notifier<JoinOrStartForm> {
  /// The group the last try entered, or null when it entered none.
  String? get entered => _entered;
  String? _entered;

  @override
  JoinOrStartForm build() {
    // An invite link opened on this phone fills the code in (decision 16).
    final seen = ref.read(seenInviteProvider);
    return seen == null
        ? const JoinOrStartForm()
        : const JoinOrStartForm().withCode(seen);
  }

  void codeChanged(String code) => state = state.withCode(code);

  void groupNameChanged(String groupName) =>
      state = state.withGroupName(groupName);

  /// Joins or starts, as the main button says. From a field's keyboard key
  /// ([from]), that field's own action. With nothing in that field the key
  /// only puts the keyboard away: it never sends the other field's try,
  /// since a start can't be undone (one group per person, decision 9).
  ///
  /// Returns the try when the server couldn't be reached, so the screen can
  /// say so in a toast whose Retry [send]s that same try again; what was
  /// typed stays. Otherwise null: it worked, a field now says what was
  /// wrong, the person is being sent on, or there was nothing to do.
  Future<JoinTry?> submit({JoinField? from}) async {
    if (state.working != null) return null;
    if (from != null) {
      if (!state.has(from)) return null;
      state = state.editedLast(from);
    }
    final attempt = state.next;
    if (attempt == null) return null;
    final name = attempt.groupName;
    if (name != null && _tooLong(name)) {
      state = state.groupNameRefused(GroupNameProblem.tooLong);
      return null;
    }
    return send(attempt);
  }

  /// Sends [attempt]: the try [submit] chose, or the one a toast named,
  /// again. Returns as [submit] does.
  Future<JoinTry?> send(JoinTry attempt) async {
    if (state.working != null) return null;
    // Read before the wait: someone may leave the screen meanwhile, and a
    // group they got into still has to reach the gate.
    final gate = ref.read(setupGateProvider.notifier);
    final crew = ref.read(crewRepositoryProvider);
    final personId = ref.read(currentPersonProvider)?.id;
    state = state.workingOn(attempt);
    _entered = null;
    final String groupId;
    try {
      final name = attempt.groupName;
      groupId =
          await (name != null
                  ? crew.startGroup(name)
                  : crew.joinGroup(attempt.code!))
              .timeout(LoadingTiming.giveUpAfter);
    } on CrewFailure catch (failure) {
      final problem = failure.problem;
      if (problem == CrewProblem.alreadyInGroup &&
          await _inAGroupAfterAll(gate, crew, personId)) {
        return null;
      }
      if (problem == CrewProblem.noProfile && await _sentToProfile(gate)) {
        return null;
      }
      return _refused(attempt, problem);
    } on Exception {
      // Out of reach, or given up on: TimeoutException is one too.
      return _unreachable(attempt);
    } catch (_) {
      // A bug, not the network: let it be seen, with the button back.
      if (ref.mounted) state = state.idle();
      rethrow;
    }
    _entered = groupId;
    gate.groupEntered(groupId);
    return null;
  }

  /// Already in a group (RD003). Perhaps this person's own start or join
  /// got in after the app stopped waiting for it, or they joined on another
  /// phone. Either way they can't get in anywhere else, so when their group
  /// turns up the gate hears of it, as if this try had worked.
  Future<bool> _inAGroupAfterAll(
    SetupGate gate,
    CrewRepository crew,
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
      gate.groupEntered(groupId);
      return true;
    } on Exception {
      // The field says what the server did; the next try looks again.
      return false;
    }
  }

  /// No profile (RD002). The gate looks again, and with no profile in fact
  /// the router takes the person to Your profile to save one: a cold
  /// start's Join has no back arrow to get there (decision 17).
  Future<bool> _sentToProfile(SetupGate gate) async {
    await gate.retry();
    return !ref.mounted ||
        ref.read(setupStageProvider) == SetupStage.needsProfile;
  }

  /// What the server refused, under the field the try came from. Once that
  /// field has been edited the answer is about what was typed before, so
  /// it isn't shown.
  ///
  /// Already in a group (RD003) is no longer refused (Sprint 16): if an
  /// older server says so, the toast says the try didn't go through.
  JoinTry? _refused(JoinTry attempt, CrewProblem problem) {
    if (!ref.mounted) return null;
    if (attempt.starts) {
      final why = switch (problem) {
        CrewProblem.noProfile => GroupNameProblem.noProfile,
        CrewProblem.nameRefused =>
          _tooLong(attempt.groupName!)
              ? GroupNameProblem.tooLong
              : GroupNameProblem.refused,
        _ => null,
      };
      if (why == null) return _unreachable(attempt);
      state = state.stillHolds(attempt)
          ? state.groupNameRefused(why)
          : state.idle();
      return null;
    }
    final why = switch (problem) {
      CrewProblem.codeNotFound => CodeProblem.notFound,
      CrewProblem.codeExpired => CodeProblem.expired,
      CrewProblem.noProfile => CodeProblem.noProfile,
      CrewProblem.tooManyCodeTries => CodeProblem.tooManyTries,
      _ => null,
    };
    if (why == null) return _unreachable(attempt);
    state = state.stillHolds(attempt) ? state.codeRefused(why) : state.idle();
    return null;
  }

  JoinTry? _unreachable(JoinTry attempt) {
    if (!ref.mounted) return null;
    state = state.idle();
    return attempt;
  }

  /// Whether [name] runs past the group name limit, when it is known.
  bool _tooLong(String name) {
    final max = ref.read(nameLimitsProvider).value?.groupName;
    return max != null && name.runes.length > max;
  }
}

/// Join or start a group's state, fresh each time the screen opens.
final joinOrStartProvider =
    NotifierProvider.autoDispose<JoinOrStartController, JoinOrStartForm>(
      JoinOrStartController.new,
    );
