/// Why the bell's list or its count didn't load, in words a screen can say.
///
/// Nothing on these screens can put any of them right but trying again,
/// so each reads as the list not loading.
enum InboxProblem {
  /// Nobody is signed in (RD001), or the grants refused the read (42501).
  /// The app never asks signed out: sign-in comes first.
  signedOut,

  /// The caller has no profile yet (RD002), so there is no seen time to
  /// move.
  noProfile,

  /// Anything else, no connection included.
  unreachable,
}

/// A read of the bell's list, its count or its seen time that didn't work.
class InboxFailure implements Exception {
  const InboxFailure(this.problem);

  final InboxProblem problem;

  @override
  String toString() => 'InboxFailure(${problem.name})';
}

/// The problem a server error code means. The code is the SQLSTATE the
/// server raised, which PostgREST passes on as the error's code (the
/// `create_pushes` migration's header lists them). Only the code is read,
/// never the message.
InboxProblem inboxProblemForCode(String? code) => switch (code) {
  'RD001' || '42501' => InboxProblem.signedOut,
  'RD002' => InboxProblem.noProfile,
  _ => InboxProblem.unreachable,
};
