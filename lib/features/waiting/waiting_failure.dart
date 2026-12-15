/// Why reading Who hasn't, or Nudge all, didn't work, in words a screen can
/// say. Read by the server's SQLSTATE alone, never its message
/// (`20261215014500_nudges.sql`, `event_waiting` and `nudge_all`).
enum WaitingProblem {
  /// The host pressed Nudge all on this event in the last 24 hours
  /// (RD016). [WaitingFailure.backAt] says when it comes back.
  tooSoon,

  /// Nobody is waiting any more (RD017).
  nothingToNudge,

  /// No such event, or the caller isn't its host or can't see it, which
  /// the server doesn't tell apart; or nobody is signed in (RD007, RD001).
  notFound,

  /// The access rules refused the request (42501).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A read of Who hasn't, or a Nudge all, that didn't work.
class WaitingFailure implements Exception {
  const WaitingFailure(this.problem, {this.backAt});

  final WaitingProblem problem;

  /// With tooSoon, when Nudge all comes back, from the error's detail;
  /// null when it couldn't be read.
  final DateTime? backAt;

  /// The failure a server error means: its code, which PostgREST passes
  /// on as the error's code, and for RD016 its detail, when Nudge all comes
  /// back as UTC ISO 8601.
  factory WaitingFailure.fromServer(String? code, String? detail) {
    final problem = switch (code) {
      'RD016' => WaitingProblem.tooSoon,
      'RD017' => WaitingProblem.nothingToNudge,
      'RD007' || 'RD001' => WaitingProblem.notFound,
      '42501' => WaitingProblem.refused,
      _ => WaitingProblem.unreachable,
    };
    final back = problem == WaitingProblem.tooSoon && detail != null
        ? DateTime.tryParse(detail)?.toUtc()
        : null;
    return WaitingFailure(problem, backAt: back);
  }

  @override
  String toString() => 'WaitingFailure(${problem.name}, $backAt)';
}
