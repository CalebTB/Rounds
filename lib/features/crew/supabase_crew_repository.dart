import 'package:supabase_flutter/supabase_flutter.dart';

import 'crew_failure.dart';
import 'crew_group.dart';
import 'crew_repository.dart';
import 'group_invite.dart';
import 'supabase_membership_changes.dart';

/// The crew in `groups`, `memberships` and `profiles`, and the server
/// functions `start_group`, `join_group`, `group_invite`,
/// `replace_group_invite`, `rename_group`, `set_group_photo`,
/// `remove_member`, `leave_group` and `transfer_ownership`.
///
/// Profiles are read by named columns: nobody has the select privilege on
/// `birth_year`, so `select *` is refused.
class SupabaseCrewRepository implements CrewRepository {
  SupabaseCrewRepository(this._client);

  final SupabaseClient _client;

  static const _groups = 'groups';
  static const _memberships = 'memberships';

  /// PostgREST's code when `.single()` finds no row. Row-level security
  /// hides a group from anyone who isn't an active member, so that is what
  /// a non-member reading a group gets.
  static const _noRow = 'PGRST116';

  /// Read as a list of at most one, not `.maybeSingle()`: postgrest-dart
  /// replaces an error on such a read with one whose code is the HTTP
  /// status, so a refused read's SQLSTATE would be lost (Sprint 4,
  /// decision 12).
  @override
  Future<String?> myGroupId(String personId) async {
    final rows = await _client
        .from(_memberships)
        .select('group_id')
        .eq('user_id', personId)
        .isFilter('left_at', null)
        .limit(1);
    return rows.isEmpty ? null : rows.single['group_id'] as String;
  }

  @override
  Future<List<String>> myGroupIds(String personId) async {
    final rows = await _client
        .from(_memberships)
        .select('group_id')
        .eq('user_id', personId)
        .isFilter('left_at', null)
        .order('joined_at')
        .order('group_id');
    return [for (final row in rows) row['group_id'] as String];
  }

  @override
  Future<CrewGroup> group(String groupId) async {
    try {
      return await _readGroup(groupId);
    } on PostgrestException catch (error) {
      throw CrewFailure(
        error.code == _noRow
            ? CrewProblem.notAMember
            : crewProblemForCode(error.code),
      );
    } on Exception {
      throw const CrewFailure(CrewProblem.unreachable);
    }
  }

  Future<CrewGroup> _readGroup(String groupId) async {
    final group = await _client
        .from(_groups)
        .select('id, name, owner_id, photo_url')
        .eq('id', groupId)
        .single();
    final rows = await _client
        .from(_memberships)
        .select(
          'user_id, role, joined_at, '
          'person:profiles(display_name, birth_month, birth_day)',
        )
        .eq('group_id', groupId)
        .isFilter('left_at', null)
        .order('joined_at', ascending: true)
        .order('user_id', ascending: true);
    return CrewGroup(
      id: group['id'] as String,
      name: group['name'] as String,
      ownerId: group['owner_id'] as String,
      photoPath: group['photo_url'] as String?,
      members: [for (var i = 0; i < rows.length; i++) _member(rows[i], i)],
    );
  }

  static CrewMember _member(Map<String, dynamic> row, int joinOrder) {
    final person = row['person'] as Map<String, dynamic>;
    return CrewMember(
      id: row['user_id'] as String,
      firstName: person['display_name'] as String,
      // Null for a profile made on the website with no birthday yet
      // (Sprint 18): 0, as `CrewMember.hasBirthday` reads it.
      birthMonth: (person['birth_month'] as num?)?.toInt() ?? 0,
      birthDay: (person['birth_day'] as num?)?.toInt() ?? 0,
      role: row['role'] == 'owner' ? CrewRole.owner : CrewRole.member,
      joinedAt: DateTime.parse(row['joined_at'] as String),
      joinOrder: joinOrder,
    );
  }

  @override
  Future<String> startGroup(String name) => _call(
    () => _client.rpc<String>('start_group', params: {'group_name': name}),
  );

  /// `join_group` answers null for a code no invite has, so the miss it
  /// records isn't rolled back by an error (Sprint 4).
  @override
  Future<String> joinGroup(String code) async {
    final groupId = await _call(
      () => _client.rpc<String?>('join_group', params: {'invite_code': code}),
    );
    if (groupId == null) throw const CrewFailure(CrewProblem.codeNotFound);
    return groupId;
  }

  @override
  Future<GroupInvite> invite(String groupId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'group_invite',
      params: {'group_id': groupId},
    );
    final row = rows.single as Map<String, dynamic>;
    return GroupInvite(
      code: row['code'] as String,
      expiresAt: DateTime.parse(row['expires_at'] as String),
    );
  });

  @override
  Future<GroupInvite> replaceInvite(String groupId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'replace_group_invite',
      params: {'group_id': groupId},
    );
    final row = rows.single as Map<String, dynamic>;
    return GroupInvite(
      code: row['code'] as String,
      expiresAt: DateTime.parse(row['expires_at'] as String),
    );
  });

  @override
  Future<void> renameGroup(String groupId, String name) => _call(
    () => _client.rpc<void>(
      'rename_group',
      params: {'group_id': groupId, 'new_name': name},
    ),
  );

  @override
  Future<void> setGroupPhoto(String groupId, String? photoPath) => _call(
    () => _client.rpc<void>(
      'set_group_photo',
      params: {'group_id': groupId, 'photo_path': photoPath},
    ),
  );

  @override
  Future<void> removeMember(String groupId, String memberId) => _call(
    () => _client.rpc<void>(
      'remove_member',
      params: {'group_id': groupId, 'member_id': memberId},
    ),
  );

  @override
  Future<void> leaveGroup(String groupId) => _call(
    () => _client.rpc<void>('leave_group', params: {'group_id': groupId}),
  );

  @override
  Future<void> transferOwnership(String groupId, String newOwnerId) => _call(
    () => _client.rpc<void>(
      'transfer_ownership',
      params: {'group_id': groupId, 'new_owner_id': newOwnerId},
    ),
  );

  @override
  Future<bool> hasUnpaidShares(String groupId) => _call(
    () => _client.rpc<bool>(
      'group_has_unpaid_shares',
      params: {'group_id': groupId},
    ),
  );

  @override
  Future<void> deleteGroup(String groupId) => _call(
    () => _client.rpc<void>('delete_group', params: {'group_id': groupId}),
  );

  @override
  Stream<void> membershipChanges(String personId) =>
      SupabaseMembershipChanges(_client).forPerson(personId);

  /// Runs a server function, and turns its error into a [CrewFailure] by
  /// the error's code alone.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw CrewFailure(crewProblemForCode(error.code));
    } on Exception {
      throw const CrewFailure(CrewProblem.unreachable);
    }
  }
}
