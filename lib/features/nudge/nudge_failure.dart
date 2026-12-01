/// Why a nudge didn't go, in words a screen can say. Read by the server's
/// SQLSTATE alone, never its message
/// (`20261201002555_create_pushes.sql`, `send_nudge`).
enum NudgeProblem {
  /// They already had a nudge of this kind about this event in the last
  /// 24 hours (RD016).
  tooSoon,

  /// There is nothing to nudge them about: they have answered, they aren't
  /// an active member of the group any more, or the event is over (RD017).
  nothingToNudge,

  /// The event is cancelled (RD015).
  cancelled,

  /// No such event, or the caller isn't its host and an active member of
  /// its group, which the server doesn't tell apart; or nobody is signed in
  /// (RD007, RD001).
  notFound,

  /// A Secret Santa nudge, and the event has Secret Santa switched off
  /// (RD012).
  off,

  /// A Secret Santa nudge, and names are drawn (RD009).
  alreadyDrawn,

  /// The access rules refused the request (42501).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A nudge, or a read of the nudges sent, that didn't work.
class NudgeFailure implements Exception {
  const NudgeFailure(this.problem);

  final NudgeProblem problem;

  @override
  String toString() => 'NudgeFailure(${problem.name})';
}

/// The problem a server error code means: the SQLSTATE the server raised,
/// which PostgREST passes on as the error's code.
NudgeProblem nudgeProblemForCode(String? code) => switch (code) {
  'RD016' => NudgeProblem.tooSoon,
  'RD017' => NudgeProblem.nothingToNudge,
  'RD015' => NudgeProblem.cancelled,
  'RD007' || 'RD001' => NudgeProblem.notFound,
  'RD012' => NudgeProblem.off,
  'RD009' => NudgeProblem.alreadyDrawn,
  '42501' => NudgeProblem.refused,
  _ => NudgeProblem.unreachable,
};
