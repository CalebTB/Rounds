import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'group_limits.dart';
import 'group_limits_providers.dart';

/// One person's read of one group: whose phone asks, and about which
/// group. A group's limits are kept by both, so one person's answer is
/// never the next's on the same phone.
typedef GroupOfPerson = ({String personId, String groupId});

/// One group's limits as the server last gave them to one person
/// (`groupLimitsOfProvider`, behind `groupLimitsProvider`).
///
/// It reads them once when first asked, and keeps them while that person
/// is signed in. [readAgain] asks again quietly: what shows stays while it
/// does, and stays when the read fails, so a screen never falls back to
/// the free look for a moment because the phone went offline.
///
/// Each answer is kept on the phone as whether the group has Rounds+
/// (`GroupPlusMemory`).
class GroupLimitsController extends AsyncNotifier<GroupLimits> {
  GroupLimitsController(this.asked);

  /// Whose limits these are, and which group's.
  final GroupOfPerson asked;

  /// Whether a read started by [readAgain] runs, and whether another was
  /// asked for meanwhile: one more follows it, however many asked.
  bool _reading = false;
  bool _again = false;

  @override
  Future<GroupLimits> build() => _read();

  /// Asks the server again, quietly. A read already on its way is followed
  /// by one more, so what lands is never older than the call.
  Future<void> readAgain() async {
    if (_reading) {
      _again = true;
      return;
    }
    _reading = true;
    try {
      do {
        _again = false;
        await _readQuietly();
      } while (_again && ref.mounted);
    } finally {
      _reading = false;
    }
  }

  Future<void> _readQuietly() async {
    try {
      final limits = await _read();
      if (ref.mounted) state = AsyncData(limits);
    } on Exception catch (error, stack) {
      if (ref.mounted && !state.hasValue) state = AsyncError(error, stack);
    }
  }

  Future<GroupLimits> _read() async {
    final limits = await ref
        .read(groupLimitsRepositoryProvider)
        .read(asked.groupId);
    unawaited(_remember(limits.hasPlus));
    return limits;
  }

  /// Best effort: when the phone can't write it, the next open shows the
  /// free look until the server answers.
  Future<void> _remember(bool hasPlus) async {
    try {
      await ref
          .read(groupPlusMemoryProvider)
          .remember(
            personId: asked.personId,
            groupId: asked.groupId,
            hasPlus: hasPlus,
          );
    } on Exception {
      return;
    }
  }
}
