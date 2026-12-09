import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How many circles each group's Crew tab last showed, by the group's id,
/// so the Crew skeleton holds that many tiles while the tab loads again
/// (Sprint 16.7, from 16.5's rough edges). Kept for as long as the app
/// runs, not on the phone: the first load after a launch holds none.
final circleCountsProvider = NotifierProvider<CircleCounts, Map<String, int>>(
  CircleCounts.new,
);

class CircleCounts extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  /// The Crew tab for [groupId] has just shown [count] circles.
  void saw(String groupId, int count) {
    if (state[groupId] == count) return;
    state = {...state, groupId: count};
  }
}
