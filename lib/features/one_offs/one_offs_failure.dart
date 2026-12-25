/// Why a one-off's read or change didn't work, in words a screen can say
/// (Sprint 17).
enum OneOffsProblem {
  /// No such event the caller reaches (RD007), or nobody is signed in
  /// (RD001, 42501).
  notFound,

  /// Only the event's host can (RD056).
  notHost,

  /// The event doesn't take guests (RD057).
  guestsOff,

  /// The caller reaches it as a member of its group, not as its one-off's
  /// host or a guest (RD058).
  notAGuest,

  /// The host can leave their one-off only once it is over (RD059).
  notOver,

  /// The link's code is unknown or ended (RD054).
  linkNotFound,

  /// The event has a group (RD060).
  notAOneOff,

  /// No guest row matches: a bad link code or guest token, or a guest
  /// already removed (RD055).
  guestNotFound,

  /// The event is cancelled (RD015).
  cancelled,

  /// The server turned down what was sent, as a group name it can't take
  /// (23514), or an email that can't be one.
  refused,

  /// Nobody's profile yet (RD002): a claim of web answers waits for Your
  /// profile (Sprint 18).
  noProfile,

  /// A code for "Answered an invite on the web?" that is wrong, expired
  /// or used, alike (Sprint 18).
  wrongCode,

  /// Too many codes asked for one email or from one address (RD047, the
  /// `guest` function's `too_many_codes`; Sprint 18).
  tooManyCodes,

  /// Anything else, no connection included.
  unreachable,
}

/// A one-off read or change that didn't work.
class OneOffsFailure implements Exception {
  const OneOffsFailure(this.problem);

  final OneOffsProblem problem;

  @override
  String toString() => 'OneOffsFailure(${problem.name})';
}

/// The problem a server error code means: only the SQLSTATE is read.
OneOffsProblem oneOffsProblemForCode(String? code) => switch (code) {
  'RD001' || 'RD007' || '42501' => OneOffsProblem.notFound,
  'RD002' => OneOffsProblem.noProfile,
  'RD047' => OneOffsProblem.tooManyCodes,
  'RD054' => OneOffsProblem.linkNotFound,
  'RD056' => OneOffsProblem.notHost,
  'RD057' => OneOffsProblem.guestsOff,
  'RD058' => OneOffsProblem.notAGuest,
  'RD059' => OneOffsProblem.notOver,
  'RD060' => OneOffsProblem.notAOneOff,
  'RD055' => OneOffsProblem.guestNotFound,
  'RD015' => OneOffsProblem.cancelled,
  '23514' => OneOffsProblem.refused,
  _ => OneOffsProblem.unreachable,
};
