/// Why making, changing or reading circles didn't work, in words a screen
/// can say.
enum CircleProblem {
  /// The caller isn't an active member of the group (RD006).
  notAMember,

  /// No such circle, it was deleted, or the caller isn't in it (RD049).
  circleNotFound,

  /// A circle needs at least one other person (RD050).
  needsPeople,

  /// Only whoever started the circle can change or delete it (RD051).
  notCreator,

  /// Someone picked isn't an active member of the group now (RD023).
  memberGone,

  /// The server refused the name (23514): empty once trimmed, more than
  /// one line, nothing visible, a text-direction control, or too long.
  nameRefused,

  /// Anything else, no connection included.
  unreachable,
}

/// A circle change or read that didn't work.
class CircleFailure implements Exception {
  const CircleFailure(this.problem);

  final CircleProblem problem;

  @override
  String toString() => 'CircleFailure(${problem.name})';
}

/// The problem a server error code means. Only the code is read, never the
/// message (the codes are listed in the circles migration's header).
CircleProblem circleProblemForCode(String? code) => switch (code) {
  'RD006' => CircleProblem.notAMember,
  'RD049' => CircleProblem.circleNotFound,
  'RD050' => CircleProblem.needsPeople,
  'RD051' => CircleProblem.notCreator,
  'RD023' => CircleProblem.memberGone,
  '23514' => CircleProblem.nameRefused,
  _ => CircleProblem.unreachable,
};
