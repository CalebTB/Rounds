import 'search_results.dart';

/// Searches one group's events, messages and places.
abstract interface class SearchRepository {
  /// What [groupId] has for [query]. Throws a [SearchFailure] when the
  /// search can't be answered.
  Future<SearchResults> search({
    required String groupId,
    required String query,
  });
}

/// Why a search wasn't answered.
enum SearchProblem {
  /// The group has no Rounds+ now (RD105, `plus_only`): search closes
  /// without a word (plan, Decided 17).
  plusOnly,

  /// The person isn't in the group any more, or isn't signed in (RD001,
  /// RD006).
  notAMember,

  /// Anything else: no answer, or one that can't be read.
  failed,
}

class SearchFailure implements Exception {
  const SearchFailure(this.problem);

  final SearchProblem problem;

  @override
  String toString() => 'SearchFailure(${problem.name})';
}
