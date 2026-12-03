import 'package:supabase_flutter/supabase_flutter.dart';

import 'profile_photo_paths.dart';

/// The photo paths from `profiles.avatar_url`. The table's row policy
/// already keeps the rows to the signed-in person and their active
/// crewmates, so every row returned is a face they may see.
class SupabaseProfilePhotoPaths implements ProfilePhotoPaths {
  SupabaseProfilePhotoPaths(this._client);

  final SupabaseClient _client;

  @override
  Future<Map<String, String>> read() async {
    final rows = await _client
        .from('profiles')
        .select('id, avatar_url')
        .not('avatar_url', 'is', null);
    return {
      for (final row in rows)
        if (row['avatar_url'] case final String path) row['id'] as String: path,
    };
  }
}
