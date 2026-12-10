/// Why starting a group, joining one or getting its invite didn't work, in
/// words a screen can say.
enum CrewProblem {
  /// No invite has that code: `join_group` answers null (Sprint 4), where
  /// it raised RD004 before. The board's mistyped-code line.
  codeNotFound,

  /// The code's invite expired or was replaced (RD005).
  codeExpired,

  /// The caller is already in a group (RD003): one group per person
  /// (decision 9).
  alreadyInGroup,

  /// The caller has no profile yet (RD002).
  noProfile,

  /// The server refused the group's name (23514): empty once trimmed, more
  /// than one line, nothing visible, a text-direction control, or too long.
  nameRefused,

  /// The caller isn't an active member of that group (RD006).
  notAMember,

  /// The caller has typed too many wrong codes in the last hour (RD014,
  /// Sprint 4 decision 5): every code is refused until the oldest miss is
  /// an hour old.
  tooManyCodeTries,

  /// The caller isn't the group's owner (any more: ownership may have
  /// moved on another phone) (RD021).
  notTheOwner,

  /// The owner tried to leave before transferring ownership (RD022).
  ownerMustTransfer,

  /// The person picked to remove or make owner isn't an active member now,
  /// or is the caller (RD023).
  memberGone,

  /// The owner tried to delete the group while a cost in it still has an
  /// unpaid share (RD038).
  unpaidShares,

  /// Anything else, no connection included.
  unreachable,
}

/// A start, join or invite that didn't work.
class CrewFailure implements Exception {
  const CrewFailure(this.problem);

  final CrewProblem problem;

  @override
  String toString() => 'CrewFailure(${problem.name})';
}

/// The problem a server error code means. The code is the SQLSTATE the
/// server function raised, which PostgREST passes on as the error's code
/// (the migration's header lists them). Only the code is read, never the
/// message. Not signed in (RD001) can't be put right on these screens, so
/// it reads as the server not being reached, as does any other code.
CrewProblem crewProblemForCode(String? code) => switch (code) {
  'RD002' => CrewProblem.noProfile,
  'RD003' => CrewProblem.alreadyInGroup,
  'RD004' => CrewProblem.codeNotFound,
  'RD005' => CrewProblem.codeExpired,
  'RD006' => CrewProblem.notAMember,
  'RD014' => CrewProblem.tooManyCodeTries,
  'RD021' => CrewProblem.notTheOwner,
  'RD022' => CrewProblem.ownerMustTransfer,
  'RD023' => CrewProblem.memberGone,
  'RD038' => CrewProblem.unpaidShares,
  '23514' => CrewProblem.nameRefused,
  _ => CrewProblem.unreachable,
};
