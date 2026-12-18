/// Why a birthday call didn't go through (bday-1). Part A names the
/// server's codes in its migration's header and maps them in
/// [birthdayProblemForCode].
enum BirthdayProblem {
  /// No such plan, or the caller can't read it: not in its group, or it is
  /// their own birthday.
  notFound,

  /// The card has gone out, so a note written before can't change
  /// (Builds 3).
  sent,

  /// The note is empty or longer than `birthday_note_max_length`.
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A birthday call that didn't go through, and why.
class BirthdayFailure implements Exception {
  const BirthdayFailure(this.problem);

  final BirthdayProblem problem;

  @override
  String toString() => 'BirthdayFailure(${problem.name})';
}

/// The problem a server error [code] stands for. Part A adds its codes.
BirthdayProblem birthdayProblemForCode(String? code) => switch (code) {
  'RD006' || 'RD001' || '42501' => BirthdayProblem.notFound,
  '23514' => BirthdayProblem.refused,
  _ => BirthdayProblem.unreachable,
};
