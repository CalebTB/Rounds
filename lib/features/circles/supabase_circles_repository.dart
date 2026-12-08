import 'package:supabase_flutter/supabase_flutter.dart';

import 'circle.dart';
import 'circle_failure.dart';
import 'circles_repository.dart';

/// [CirclesRepository] on the circles server functions.
class SupabaseCirclesRepository implements CirclesRepository {
  const SupabaseCirclesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<Circle>> groupCircles(String groupId) async {
    final rows = await _call(
      () => _client.rpc<List<dynamic>>(
        'group_circles',
        params: {'target_group_id': groupId},
      ),
    );
    return [for (final row in rows) circleFromRow(row as Map<String, dynamic>)];
  }

  @override
  Future<String> create({
    required String groupId,
    required String name,
    required List<String> personIds,
  }) => _call(
    () => _client.rpc<String>(
      'create_circle',
      params: {
        'target_group_id': groupId,
        'circle_name': name,
        'people': personIds,
      },
    ),
  );

  @override
  Future<void> update({
    required String circleId,
    required String name,
    required List<String> personIds,
  }) => _call(
    () => _client.rpc<void>(
      'update_circle',
      params: {
        'target_circle_id': circleId,
        'circle_name': name,
        'people': personIds,
      },
    ),
  );

  @override
  Future<void> delete(String circleId) => _call(
    () => _client.rpc<void>(
      'delete_circle',
      params: {'target_circle_id': circleId},
    ),
  );

  /// Runs a server function, and turns its error into a [CircleFailure] by
  /// the error's code alone.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw CircleFailure(circleProblemForCode(error.code));
    } on Exception {
      throw const CircleFailure(CircleProblem.unreachable);
    }
  }
}

/// A row of `group_circles`: id, name, creator_id, member_count and
/// member_ids, oldest first.
Circle circleFromRow(Map<String, dynamic> row) => Circle(
  id: row['id'] as String,
  name: row['name'] as String,
  creatorId: row['creator_id'] as String,
  memberIds: [
    for (final id in row['member_ids'] as List<dynamic>) id as String,
  ],
);
