import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_icon_repository.dart';

/// Asks the server function `group_has_plus`, the one question every part
/// of Rounds+ asks (plus-1), once for each group.
class SupabaseAppIconRepository implements AppIconRepository {
  SupabaseAppIconRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Set<String>> groupsWithPlus(List<String> groupIds) async {
    final answers = await Future.wait([
      for (final groupId in groupIds)
        _client.rpc<bool>('group_has_plus', params: {'group_id': groupId}),
    ]);
    return {
      for (var i = 0; i < groupIds.length; i++)
        if (answers[i]) groupIds[i],
    };
  }
}
