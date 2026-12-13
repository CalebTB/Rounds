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

  /// The ids of the groups [personId] is an active member of, oldest
  /// joined first (Sprint 16: one person, several groups). Empty when
  /// they are in none.
  ///
  /// A refused read throws the server's error with its SQLSTATE as its
  /// code.
  Future<List<String>> myGroupIds(String personId);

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

  /// Revokes the group's live invite and makes a fresh one good for 7
  /// days: the old code is refused from then on (Make a new code). Any
  /// active member can ask.
  ///
  /// Throws a [CrewFailure]: notAMember or unreachable.
  Future<GroupInvite> replaceInvite(String groupId);

  /// Renames the group. Owner only; the server trims the name.
  ///
  /// Throws a [CrewFailure]: notTheOwner, nameRefused, notAMember or
  /// unreachable.
  Future<void> renameGroup(String groupId, String name);

  /// Points the group at a photo already uploaded to [photoPath] in the
  /// `group-photos` bucket (`GroupPhotoStore.upload`), or back to the
  /// letter tile with null. Owner only.
  ///
  /// Throws a [CrewFailure]: notTheOwner, notAMember or unreachable.
  Future<void> setGroupPhoto(String groupId, String? photoPath);

  /// Takes [memberId] out of the group at once. Owner only, never
  /// themselves.
  ///
  /// Throws a [CrewFailure]: notTheOwner, memberGone (not an active member
  /// now, or the caller), notAMember or unreachable.
  Future<void> removeMember(String groupId, String memberId);

  /// Takes the caller out of the group at once. The owner is refused until
  /// they transfer ownership.
  ///
  /// Throws a [CrewFailure]: ownerMustTransfer, notAMember or unreachable.
  Future<void> leaveGroup(String groupId);

  /// Makes [newOwnerId] the owner; the caller stays in as a member. Owner
  /// only.
  ///
  /// Throws a [CrewFailure]: notTheOwner, memberGone, notAMember or
  /// unreachable.
  Future<void> transferOwnership(String groupId, String newOwnerId);

  /// Whether any cost on the group's events still has an unpaid share,
  /// whoever owes it, circle events included. Owner only: Group settings
  /// turns Delete group off while it is true (Caleb, Dec 10).
  ///
  /// Throws a [CrewFailure]: notTheOwner, notAMember or unreachable.
  Future<bool> hasUnpaidShares(String groupId);

  /// Deletes the group and everything in it for every member. Owner only,
  /// and refused while anything in it is still owed (Caleb, Dec 10).
  ///
  /// Throws a [CrewFailure]: notTheOwner, unpaidShares, notAMember or
  /// unreachable.
  Future<void> deleteGroup(String groupId);

  /// Fires when [personId]'s own memberships change: above all when they
  /// are removed, so the phone can leave the group's screens at once
  /// (Realtime on `memberships`). Also fires each time it joins, as
  /// `SupabaseAnswerChanges` does. A change carries nothing: read
  /// [myGroupIds] again. It never fails; without a connection it is quiet.
  Stream<void> membershipChanges(String personId);
}
