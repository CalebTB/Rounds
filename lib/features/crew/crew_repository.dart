import 'crew_group.dart';
import 'group_invite.dart';

/// The group, its members and its invites. Only this knows the tables and
/// the server functions behind them.
abstract interface class CrewRepository {
  /// The id of the group [personId] is an active member of, or null.
  ///
  /// A refused read throws the server's error with its SQLSTATE as its
  /// code.
  Future<String?> myGroupId(String personId);

  /// The group with its active members in the order they joined. Only its
  /// active members can read it.
  ///
  /// Throws a [CrewFailure]: notAMember when the caller can't see the
  /// group (not an active member of it, or no such group), or unreachable.
  Future<CrewGroup> group(String groupId);

  /// Starts a group called [name], with the caller as its owner, and
  /// returns its id. The server trims the name.
  ///
  /// Throws a [CrewFailure]: alreadyInGroup, noProfile, nameRefused or
  /// unreachable.
  Future<String> startGroup(String name);

  /// Joins the caller to the group whose invite has [code], and returns its
  /// id. The code is read in any case, with spaces and hyphens ignored. A
  /// caller already in a group gets their own group's id back for one of
  /// its own codes.
  ///
  /// Throws a [CrewFailure]: codeNotFound, codeExpired, alreadyInGroup,
  /// noProfile, tooManyCodeTries (after 10 wrong codes in an hour) or
  /// unreachable.
  Future<String> joinGroup(String code);

  /// The group's live invite, or a fresh one good for 7 days when there is
  /// none. Any active member can ask.
  ///
  /// Throws a [CrewFailure]: notAMember or unreachable.
  Future<GroupInvite> invite(String groupId);
}
