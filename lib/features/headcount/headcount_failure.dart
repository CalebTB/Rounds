/// Why a headcount call didn't go through (Chat piece 2). The server's
/// codes are in the `headcounts_and_chat_polls` migration's header.
enum HeadcountProblem {
  /// No such headcount, or the caller can't read its chat, or blocked
  /// whoever asked (RD066, and RD006 for a group they aren't in).
  notFound,

  /// It is closed (RD067).
  closed,

  /// Only whoever asked can close it (RD068).
  notAsker,

  /// The question's text was refused (23514).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A headcount call that didn't go through, and why.
class HeadcountFailure implements Exception {
  const HeadcountFailure(this.problem);

  final HeadcountProblem problem;

  @override
  String toString() => 'HeadcountFailure(${problem.name})';
}

/// The problem a server error [code] stands for.
HeadcountProblem headcountProblemForCode(String? code) => switch (code) {
  'RD066' || 'RD006' || 'RD001' || '42501' => HeadcountProblem.notFound,
  'RD067' => HeadcountProblem.closed,
  'RD068' => HeadcountProblem.notAsker,
  '23514' => HeadcountProblem.refused,
  _ => HeadcountProblem.unreachable,
};
