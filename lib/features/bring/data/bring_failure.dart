/// Why reading or changing a bring list didn't work, in words a screen can
/// say. Read by the server's SQLSTATE alone, never its message
/// (`20261203052538_create_bring_list.sql` lists them).
enum BringProblem {
  /// A friend claimed it first (RD041). The list is read again and a toast
  /// names them (Motion 20).
  taken,

  /// You already claim something on this event (RD042): Undo yours first.
  alreadyClaimed,

  /// Not yours to Undo or remove (RD043): someone else's claim, or a thing
  /// a friend added and another friend claimed, and you aren't the host.
  notYours,

  /// The event is cancelled (RD015), so its list is gone.
  cancelled,

  /// The host switched the bring list off (RD039): nothing can be added or
  /// claimed. Undo and remove still work.
  off,

  /// No such thing or event the caller can see (RD040, RD007, RD001): it
  /// was removed, or the caller left the group.
  notFound,

  /// The list holds the most things it can (RD044, `slots_max_per_event`).
  tooMany,

  /// The server refused the name (23514): empty once trimmed, or longer
  /// than `slot_label_max_length`.
  badLabel,

  /// The access rules refused a read (42501).
  refused,

  /// Anything else, no connection included.
  unreachable,
}

/// A read or change of a bring list that didn't work.
class BringFailure implements Exception {
  const BringFailure(this.problem);

  final BringProblem problem;

  @override
  bool operator ==(Object other) =>
      other is BringFailure && other.problem == problem;

  @override
  int get hashCode => problem.hashCode;

  @override
  String toString() => 'BringFailure(${problem.name})';
}
