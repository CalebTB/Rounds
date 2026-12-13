import '../crew/crew_failure.dart';

/// What one of Group settings' changes came to, in words the screen can
/// act on.
enum ManageOutcome {
  /// It went through, and the group has been read again.
  done,

  /// Another change is still on its way: this one wasn't sent.
  busy,

  /// The server refused the group's name.
  nameRefused,

  /// The caller isn't the owner any more (ownership moved on another
  /// phone). The group has been read again.
  notTheOwner,

  /// The person picked to remove or make owner has already left. The
  /// group has been read again.
  memberGone,

  /// The owner tried to leave before transferring ownership. The group has
  /// been read again.
  ownerMustTransfer,

  /// The owner tried to delete the group while a cost in it is still owed
  /// on. The group has been read again, and whether it is owed on too.
  unpaidShares,

  /// The caller isn't in the group any more: the setup gate has heard, and
  /// sends them to Join or start a group.
  notAMember,

  /// The server couldn't be reached, or gave no answer in time.
  failed;

  /// The outcome a refused change means.
  static ManageOutcome of(CrewProblem problem) => switch (problem) {
    CrewProblem.nameRefused => nameRefused,
    CrewProblem.notTheOwner => notTheOwner,
    CrewProblem.memberGone => memberGone,
    CrewProblem.ownerMustTransfer => ownerMustTransfer,
    CrewProblem.unpaidShares => unpaidShares,
    CrewProblem.notAMember => notAMember,
    _ => failed,
  };

  /// Whether the group was read again after it, so the screen shows where
  /// things stand now.
  bool get rereads =>
      this == done ||
      this == notTheOwner ||
      this == memberGone ||
      this == ownerMustTransfer ||
      this == unpaidShares;
}
