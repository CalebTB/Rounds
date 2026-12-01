import 'package:supabase_flutter/supabase_flutter.dart';

import 'blocks_repository.dart';
import 'reports_repository.dart';

/// Reports in the `reports` table, inserted straight through its row-level
/// security: a person reports only someone in their group, as themselves.
class SupabaseReportsRepository implements ReportsRepository {
  SupabaseReportsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<void> reportMember({
    required String reporterId,
    required String personId,
  }) async {
    try {
      await _client.from('reports').insert({
        'reporter_id': reporterId,
        'reported_user_id': personId,
      });
    } on Exception {
      throw const MemberActionFailure();
    }
  }
}
