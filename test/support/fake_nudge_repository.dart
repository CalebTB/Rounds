import 'dart:async';

import 'package:rounds/features/nudge/nudge_failure.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/nudge/nudge_repository.dart';

/// One nudge the host sent: about which event, to whom, of what kind.
typedef SentNudge = ({String eventId, String personId, NudgeKind kind});

/// Nudges in memory. Each one sent is kept in [sent], and refused with
/// tooSoon when the same person, kind and event had one already, as the
/// server's 24 hours would; [nudgedBefore] holds those sent before the
/// test began.
///
/// [sendFailure] makes every send fail with it, and [readFailure] every
/// read of who was nudged. While [sendHold] is set every send waits on it
/// first.
class FakeNudgeRepository implements NudgeRepository {
  final sent = <SentNudge>[];
  final nudgedBefore = <SentNudge>{};
  NudgeProblem? sendFailure;
  NudgeProblem? readFailure;
  Completer<void>? sendHold;

  /// How many times who was nudged has been read.
  int reads = 0;

  Set<SentNudge> get _all => {...nudgedBefore, ...sent};

  @override
  Future<void> send(String eventId, String personId, NudgeKind kind) async {
    await sendHold?.future;
    final failure = sendFailure;
    if (failure != null) throw NudgeFailure(failure);
    final nudge = (eventId: eventId, personId: personId, kind: kind);
    if (_all.contains(nudge)) throw const NudgeFailure(NudgeProblem.tooSoon);
    sent.add(nudge);
  }

  @override
  Future<Set<String>> nudgedRecently(String eventId, NudgeKind kind) async {
    reads++;
    final failure = readFailure;
    if (failure != null) throw NudgeFailure(failure);
    return {
      for (final nudge in _all)
        if (nudge.eventId == eventId && nudge.kind == kind) nudge.personId,
    };
  }
}
