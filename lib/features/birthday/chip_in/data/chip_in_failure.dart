/// Why a chip-in call didn't go through (bday-3). The server's codes are
/// in `20261218200000_birthday_chip_in.sql`'s header, mapped in
/// [chipInProblemForCode].
enum ChipInProblem {
  /// No such plan or chip-in, or the caller can't read it: not in the
  /// plan's group, it is their own birthday, or the plan has closed.
  notFound,

  /// The plan already has a chip-in, so a second start is refused; show
  /// the first (Done when 1).
  started,

  /// Only the organiser changes or cancels a chip-in (Decided 6).
  notOrganiser,

  /// Someone other than the organiser has marked paid, so it can't be
  /// cancelled (Decided 6).
  othersPaid,

  /// The gift, link, target or amount is empty, too long, or out of range
  /// (Decided 3).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A chip-in call that didn't go through, and why.
class ChipInFailure implements Exception {
  const ChipInFailure(this.problem);

  final ChipInProblem problem;

  @override
  String toString() => 'ChipInFailure(${problem.name})';
}

/// The problem a server error [code] stands for: RD086
/// birthday_plan_not_found, RD090 chip_in_not_found, RD091 chip_in_started,
/// RD092 chip_in_not_organiser, RD093 chip_in_paid_in, and 23514
/// chip_in_bad.
ChipInProblem chipInProblemForCode(String? code) => switch (code) {
  'RD086' || 'RD090' || 'RD001' || '42501' => ChipInProblem.notFound,
  'RD091' => ChipInProblem.started,
  'RD092' => ChipInProblem.notOrganiser,
  'RD093' => ChipInProblem.othersPaid,
  '23514' => ChipInProblem.refused,
  _ => ChipInProblem.unreachable,
};
