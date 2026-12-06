import 'package:supabase_flutter/supabase_flutter.dart';

import 'blocks_repository.dart';
import 'reports_repository.dart';

/// Reports in the `reports` table, inserted straight through its row-level
/// security: a person reports only someone in their group, as themselves.
class SupabaseReportsRepository implements ReportsRepository {
  SupabaseReportsRepository(this._client);

  final SupabaseClient _client;

  /// Postgres' unique_violation: the reporter already has an open report
  /// of this person.
  static const _alreadyReported = '23505';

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
    } on PostgrestException catch (error) {
      // One open report per reporter and person (Sprint 14.5): a second
      // while the first is open is a unique violation, and changes nothing.
      if (error.code == _alreadyReported) return;
      throw const MemberActionFailure();
    } on Exception {
      throw const MemberActionFailure();
    }
  }
}
