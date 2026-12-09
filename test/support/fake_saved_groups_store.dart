import 'dart:async';

import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/groups/saved_groups_store.dart';

/// The saved groups lists in memory, one per person. Set [failure] to make
/// every call throw, or [hold] to keep them waiting.
class FakeSavedGroupsStore implements SavedGroupsStore {
  /// By person.
  final lists = <String, List<GroupSummary>>{};
  final cleared = <String>[];

  Object? failure;
  Completer<void>? hold;

  @override
  Future<List<GroupSummary>?> read(String personId) async {
    await _check();
    return lists[personId];
  }

  @override
  Future<void> write(String personId, List<GroupSummary> groups) async {
    await _check();
    lists[personId] = List.of(groups);
  }

  @override
  Future<void> clear(String personId) async {
    await _check();
    cleared.add(personId);
    lists.remove(personId);
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
