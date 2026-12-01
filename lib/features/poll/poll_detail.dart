import 'package:flutter/foundation.dart';

import 'poll_option.dart';

/// A date poll's days and everyone's votes on them (`date_poll_options`,
/// `date_poll_votes`): what the vote rows, Everyone's answers and the
/// host's ranked days read (Sprint 7).
///
/// Kept after the host picks, read-only. A person with no vote on a day
/// has no entry for it: they haven't answered that day.
@immutable
class PollDetail {
  PollDetail({
    required List<PollOption> options,
    this.votes = const {},
    this.votedAt = const {},
  }) : options = List.unmodifiable(options);

  /// The days offered, earliest first.
  final List<PollOption> options;

  /// Each day's votes by its option id, then by the person's id: true for
  /// Can, false for Can't.
  final Map<String, Map<String, bool>> votes;

  /// When each person last voted, by their id: whoever voted at all.
  final Map<String, DateTime> votedAt;

  /// [personId]'s vote on [optionId]: true, false, or null when they
  /// haven't answered that day.
  bool? voteOf(String optionId, String? personId) => votes[optionId]?[personId];

  /// Whether [personId] has answered any day. Someone who hasn't is
  /// listed for the host with Nudge.
  bool hasAnswered(String? personId) => votedAt.containsKey(personId);

  /// How many of [memberIds] said Can on [optionId]. Votes of people who
  /// have left aren't counted.
  int canCount(String optionId, Iterable<String> memberIds) {
    final day = votes[optionId];
    if (day == null) return 0;
    return memberIds.where((id) => day[id] ?? false).length;
  }

  /// How many of [memberIds] have answered any day.
  int answeredCount(Iterable<String> memberIds) =>
      memberIds.where(hasAnswered).length;

  /// [options] with the most Can among [memberIds] first; a tie keeps
  /// the earlier day first (MvpPollHost).
  List<PollOption> ranked(Iterable<String> memberIds) {
    final members = memberIds.toList();
    final order = {for (final (i, o) in options.indexed) o.id: i};
    return [...options]..sort((a, b) {
      final byCount = canCount(
        b.id,
        members,
      ).compareTo(canCount(a.id, members));
      return byCount != 0 ? byCount : order[a.id]!.compareTo(order[b.id]!);
    });
  }

  /// The ids of the days with the most Can among [memberIds], when at
  /// least one person can: the tinted column of Everyone's answers. Empty
  /// while nobody can make any day.
  Set<String> bestOptionIds(Iterable<String> memberIds) {
    final members = memberIds.toList();
    var most = 0;
    final best = <String>{};
    for (final option in options) {
      final count = canCount(option.id, members);
      if (count == 0 || count < most) continue;
      if (count > most) {
        most = count;
        best.clear();
      }
      best.add(option.id);
    }
    return best;
  }

  @override
  bool operator ==(Object other) =>
      other is PollDetail &&
      listEquals(other.options, options) &&
      _sameVotes(other.votes, votes) &&
      mapEquals(other.votedAt, votedAt);

  static bool _sameVotes(
    Map<String, Map<String, bool>> a,
    Map<String, Map<String, bool>> b,
  ) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (!mapEquals(entry.value, b[entry.key])) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(options),
    Object.hashAllUnordered([
      for (final day in votes.entries)
        for (final vote in day.value.entries)
          Object.hash(day.key, vote.key, vote.value),
    ]),
    Object.hashAllUnordered([
      for (final entry in votedAt.entries) Object.hash(entry.key, entry.value),
    ]),
  );

  @override
  String toString() => 'PollDetail(${options.length} days)';
}
