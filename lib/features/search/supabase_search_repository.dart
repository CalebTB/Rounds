import 'package:supabase_flutter/supabase_flutter.dart';

import 'search_repository.dart';
import 'search_results.dart';

/// Asks the server function `search_group` (search-1 Part A).
class SupabaseSearchRepository implements SearchRepository {
  SupabaseSearchRepository(this._client);

  final SupabaseClient _client;

  static const _function = 'search_group';

  @override
  Future<SearchResults> search({
    required String groupId,
    required String query,
  }) async {
    try {
      final answer = await _client.rpc<Map<String, dynamic>>(
        _function,
        params: {'group_id': groupId, 'query': query},
      );
      return SearchResults.fromJson(answer);
    } on PostgrestException catch (error) {
      throw SearchFailure(switch (error.code) {
        'RD105' => SearchProblem.plusOnly,
        'RD001' || 'RD006' => SearchProblem.notAMember,
        _ => SearchProblem.failed,
      });
    } on Object {
      // No answer at all, or one that can't be read.
      throw const SearchFailure(SearchProblem.failed);
    }
  }
}
