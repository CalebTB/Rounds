/// Why a read or change of your calendar feed didn't work, in words a
/// screen can say. Read by the server's SQLSTATE alone, never its message.
enum CalendarFeedProblem {
  /// The access rules refused the request, or nobody is signed in (42501,
  /// RD001).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A calendar feed request that didn't work.
class CalendarFeedFailure implements Exception {
  const CalendarFeedFailure(this.problem);

  final CalendarFeedProblem problem;

  @override
  String toString() => 'CalendarFeedFailure(${problem.name})';
}

/// The problem a server error code means: the SQLSTATE the server raised,
/// which PostgREST passes on as the error's code.
CalendarFeedProblem calendarFeedProblemForCode(String? code) => switch (code) {
  '42501' || 'RD001' => CalendarFeedProblem.refused,
  _ => CalendarFeedProblem.unreachable,
};
