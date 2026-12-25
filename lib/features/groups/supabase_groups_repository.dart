import 'package:supabase_flutter/supabase_flutter.dart';

import 'group_summary.dart';
import 'group_summary_json.dart';
import 'groups_repository.dart';

/// [GroupsRepository] on the server functions `my_groups`,
/// `set_group_muted` and `set_group_nudges_off`.
class SupabaseGroupsRepository implements GroupsRepository {
  SupabaseGroupsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<GroupSummary>> myGroups() async {
    final rows = await _client.rpc<List<dynamic>>('my_groups');
    return [
      for (final row in rows)
        GroupSummaryJson.fromJson(row as Map<String, dynamic>),
    ];
  }

  @override
  Future<void> setMuted(String groupId, bool muted) => _client.rpc<void>(
    'set_group_muted',
    params: {'target_group_id': groupId, 'mute': muted},
  );

  @override
  Future<void> setNudgesOff(String groupId, bool off) => _client.rpc<void>(
    'set_group_nudges_off',
    params: {'target_group_id': groupId, 'off': off},
  );
}
