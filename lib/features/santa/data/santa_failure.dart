/// Why reading or changing a Secret Santa didn't work, in words a screen
/// can say. Read by the server's SQLSTATE alone, never its message
/// (`20261129155158_create_secret_santa.sql` lists them).
enum SantaProblem {
  /// No such event the caller can read or change: it isn't in their group,
  /// they aren't its host (setup and the draw), or nobody is signed in
  /// (RD007, RD001).
  notFound,

  /// Names are drawn, so the change is refused: an answer, a pair, the gift
  /// limit or a second draw (RD009).
  alreadyDrawn,

  /// Fewer people have said "I'm in" than `secret_santa_min_people`
  /// (RD010).
  tooFew,

  /// The pairs leave no way to give everyone in it one match. The host
  /// removes a pair (RD011).
  impossible,

  /// The event has Secret Santa switched off (RD012, or no `secret_santa`
  /// row when it is read).
  off,

  /// Someone named in a pair isn't an active member of the group (RD013).
  notInGroup,

  /// The server refused a value (23514): a gift limit that is negative,
  /// not whole dollars or over the limit, a pair of one person with
  /// themselves, or a wish note or link that breaks its rule, is too long,
  /// or one link too many.
  badField,

  /// The access rules refused a read or a write (42501): the caller left
  /// the group, or answered or wrote a list that isn't theirs.
  ///
  /// Signed out arrives as this too. Without a session the grants refuse
  /// every table and function with 42501, and the code alone can't tell
  /// the two apart. The app never asks signed out: sign-in comes first.
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A read or change of a Secret Santa that didn't work.
class SantaFailure implements Exception {
  const SantaFailure(this.problem);

  final SantaProblem problem;

  @override
  String toString() => 'SantaFailure(${problem.name})';
}

/// The problem a server error code means: the SQLSTATE the server raised,
/// which PostgREST passes on as the error's code.
SantaProblem santaProblemForCode(String? code) => switch (code) {
  'RD007' || 'RD001' => SantaProblem.notFound,
  'RD009' => SantaProblem.alreadyDrawn,
  'RD010' => SantaProblem.tooFew,
  'RD011' => SantaProblem.impossible,
  'RD012' => SantaProblem.off,
  'RD013' => SantaProblem.notInGroup,
  '23514' => SantaProblem.badField,
  '42501' => SantaProblem.refused,
  _ => SantaProblem.unreachable,
};
