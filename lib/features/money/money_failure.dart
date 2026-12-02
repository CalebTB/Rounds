/// Why reading or writing money didn't work, in words a screen can say.
enum MoneyFailureKind {
  /// No answer from the server: no connection, or the request failed on
  /// its way.
  offline,

  /// The caller can't see it: nobody is signed in, they aren't an active
  /// member of the group, or the grants refused the read.
  notMember,

  /// No such cost, event or person the caller can see: deleted already,
  /// or not in their group.
  notFound,

  /// Changing or deleting a cost the caller didn't pay for.
  notPayer,

  /// Changing or deleting a cost after someone paid their share.
  alreadyPaid,

  /// A cost on a cancelled event.
  cancelled,

  /// A cost on a date poll that has no day yet.
  polling,

  /// Mark as paid with nothing unpaid between the two, or Undo after the
  /// shares changed: the screen is out of date.
  nothingToMark,

  /// A second nudge to the same person inside 24 hours.
  nudgeTooSoon,

  /// A nudge to someone who owes the caller nothing.
  nothingToNudge,

  /// The server refused it: an amount out of range, a note too long, nobody
  /// but the payer in, an id already used, or anything else.
  refused,
}

/// A money read or write that didn't work.
class MoneyFailure implements Exception {
  const MoneyFailure(this.kind);

  final MoneyFailureKind kind;

  @override
  String toString() => 'MoneyFailure(${kind.name})';
}

/// The failure a server error code means. The code is the SQLSTATE the
/// server raised, which PostgREST passes on as the error's code (the
/// `create_money` migration's header lists them). Only the code is read,
/// never the message.
MoneyFailureKind moneyFailureKindForCode(String? code) => switch (code) {
  'RD001' || 'RD002' || 'RD006' || '42501' => MoneyFailureKind.notMember,
  'RD007' || 'RD031' => MoneyFailureKind.notFound,
  'RD015' => MoneyFailureKind.cancelled,
  'RD018' => MoneyFailureKind.polling,
  'RD033' => MoneyFailureKind.notPayer,
  'RD034' => MoneyFailureKind.alreadyPaid,
  'RD036' || 'RD037' => MoneyFailureKind.nothingToMark,
  'RD016' => MoneyFailureKind.nudgeTooSoon,
  'RD017' => MoneyFailureKind.nothingToNudge,
  _ => MoneyFailureKind.refused,
};
