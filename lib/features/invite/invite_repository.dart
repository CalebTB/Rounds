import 'invite_preview.dart';

/// Why an invite couldn't be looked at.
enum InviteProblem {
  /// Too many wrong codes from this network lately (`invite_preview`'s cap).
  tooManyTries,

  /// The server couldn't be reached, or didn't answer in time.
  unreachable,
}

class InviteFailure implements Exception {
  const InviteFailure(this.problem);

  final InviteProblem problem;

  @override
  String toString() => 'InviteFailure(${problem.name})';
}

/// The one place that knows `invite_preview`. Joining stays with
/// `CrewRepository.joinGroup`.
abstract interface class InviteRepository {
  /// What the invite with [code] shows. Works signed in or out.
  ///
  /// Throws an [InviteFailure]: tooManyTries or unreachable.
  Future<InvitePreview> preview(String code);
}
