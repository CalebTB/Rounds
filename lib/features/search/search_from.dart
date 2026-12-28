import 'search_results.dart';

/// Which screen's magnifying glass opened search. What that screen holds
/// comes first in the results (plan, Decided 15).
enum SearchFrom {
  /// The Events tab: events, then messages, then places.
  events('events'),

  /// The crew chat (search-1 Part C): messages, then events, then places.
  crewChat('chat');

  const SearchFrom(this.wireName);

  /// What the route's `from` says.
  final String wireName;

  /// The screen [wireName] names, or the Events tab for anything else.
  static SearchFrom fromWire(String? wireName) {
    for (final from in values) {
      if (from.wireName == wireName) return from;
    }
    return SearchFrom.events;
  }

  /// The kinds in the order their headings show.
  List<SearchKind> get order => switch (this) {
    SearchFrom.events => const [
      SearchKind.events,
      SearchKind.messages,
      SearchKind.places,
    ],
    SearchFrom.crewChat => const [
      SearchKind.messages,
      SearchKind.events,
      SearchKind.places,
    ],
  };
}
