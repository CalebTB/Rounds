import 'package:supabase_flutter/supabase_flutter.dart';

import 'blocks_repository.dart';

/// Blocks in the `blocks` table, written straight through its row-level
/// security: a person inserts and deletes only their own blocks, of
/// someone in their group, and reads only their own.
class SupabaseBlocksRepository implements BlocksRepository {
  SupabaseBlocksRepository(this._client);

  final SupabaseClient _client;

  static const _blocks = 'blocks';

  /// Postgres' code for a row that is already there: blocking twice.
  static const _alreadyThere = '23505';

  @override
  Future<bool> isBlocked({
    required String blockerId,
    required String personId,
  }) => _guard(() async {
    final rows = await _client
        .from(_blocks)
        .select('blocked_id')
        .eq('blocker_id', blockerId)
        .eq('blocked_id', personId)
        .limit(1);
    return rows.isNotEmpty;
  });

  @override
  Future<void> block({required String blockerId, required String personId}) =>
      _guard(() async {
        try {
          await _client.from(_blocks).insert({
            'blocker_id': blockerId,
            'blocked_id': personId,
          });
        } on PostgrestException catch (error) {
          if (error.code != _alreadyThere) rethrow;
        }
      });

  @override
  Future<void> unblock({required String blockerId, required String personId}) =>
      _guard(
        () => _client
            .from(_blocks)
            .delete()
            .eq('blocker_id', blockerId)
            .eq('blocked_id', personId),
      );

  static Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on Exception {
      throw const MemberActionFailure();
    }
  }
}
