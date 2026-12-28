import 'dart:async';

import 'package:rounds/features/search/search_repository.dart';
import 'package:rounds/features/search/search_results.dart';

/// A [SearchRepository] a test fills: what each query finds, and what goes
/// wrong.
class FakeSearchRepository implements SearchRepository {
  FakeSearchRepository({Map<String, SearchResults>? answers})
    : answers = {...?answers};

  /// What each query finds, by the query as typed, lower case. A query
  /// with no answer finds nothing.
  final Map<String, SearchResults> answers;

  /// Thrown by the next searches, until set back to null.
  SearchProblem? problem;

  /// When set, every search waits for it before it answers.
  Completer<void>? gate;

  /// A search for one of these queries, lower case, waits for its own
  /// gate, so a test can let answers land out of order.
  final Map<String, Completer<void>> gates = {};

  /// Every search asked for, in order.
  final List<({String groupId, String query})> asked = [];

  @override
  Future<SearchResults> search({
    required String groupId,
    required String query,
  }) async {
    asked.add((groupId: groupId, query: query));
    await gate?.future;
    await gates[query.toLowerCase()]?.future;
    final wrong = problem;
    if (wrong != null) throw SearchFailure(wrong);
    return answers[query.toLowerCase()] ?? const SearchResults();
  }
}
