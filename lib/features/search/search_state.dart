import 'package:flutter/foundation.dart';

import '../../core/theme/theme.dart';
import 'search_marks.dart';
import 'search_results.dart';

/// Where the search for what is typed stands.
enum SearchPhase {
  /// Nothing to search for yet: under two letters.
  idle,

  /// A search is waiting for typing to rest, for the connection, or for
  /// the server's answer.
  waiting,

  /// [SearchState.results] answer [SearchState.query].
  found,

  /// The search didn't load. Try again asks once more.
  failed,
}

/// The search page's state for one group: what is typed, what was found
/// and which kind shows in full.
@immutable
class SearchState {
  const SearchState({
    this.query = '',
    this.phase = SearchPhase.idle,
    this.results,
    this.answered = '',
    this.all,
    this.closed = false,
  });

  /// What is in the field, as typed.
  final String query;
  final SearchPhase phase;

  /// The last answer, and what was typed for it ([answered]). It stays up
  /// while the next search waits (Motion 76: "Old ones stay up until
  /// then"), and goes when the field is emptied.
  final SearchResults? results;
  final String answered;

  /// The kind showing every one found, after "Show all", or null for
  /// three of each.
  final SearchKind? all;

  /// The server said the group has no Rounds+ now: search closes the way
  /// Cancel does, with no word (plan, Decided 17).
  final bool closed;

  /// Whether [query] has enough letters to search for.
  bool get canSearch => searchLetters(query) >= SearchAmounts.lettersToSearch;

  SearchState copyWith({
    String? query,
    SearchPhase? phase,
    SearchResults? Function()? results,
    String? answered,
    SearchKind? Function()? all,
    bool? closed,
  }) => SearchState(
    query: query ?? this.query,
    phase: phase ?? this.phase,
    results: results == null ? this.results : results(),
    answered: answered ?? this.answered,
    all: all == null ? this.all : all(),
    closed: closed ?? this.closed,
  );

  @override
  bool operator ==(Object other) =>
      other is SearchState &&
      other.query == query &&
      other.phase == phase &&
      other.results == results &&
      other.answered == answered &&
      other.all == all &&
      other.closed == closed;

  @override
  int get hashCode => Object.hash(query, phase, results, answered, all, closed);
}
