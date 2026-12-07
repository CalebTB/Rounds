import 'dart:async';

import 'package:rounds/features/home/saved/saved_plans.dart';
import 'package:rounds/features/home/saved/saved_plans_store.dart';

/// Home's saved plans in memory, one per person per group, with every
/// write and clear kept for the tests to check. Set [failure] to make every
/// call throw, or [hold] to keep them waiting.
class FakeSavedPlansStore implements SavedPlansStore {
  /// By person, then by group.
  final plans = <String, Map<String, SavedPlans>>{};
  final written = <SavedPlans>[];

  /// The people whose plans were all cleared, as at sign-out.
  final cleared = <String>[];

  /// The groups cleared one at a time, as on leaving one.
  final clearedGroups = <({String personId, String groupId})>[];

  Object? failure;
  Completer<void>? hold;

  /// Puts [saved] in place for its person and group, as a save before
  /// the test began would have.
  void put(SavedPlans saved) =>
      (plans[saved.personId] ??= {})[saved.groupId] = saved;

  /// [personId]'s plans for [groupId], or null.
  SavedPlans? of(String personId, String groupId) => plans[personId]?[groupId];

  @override
  Future<SavedPlans?> read(String personId, String groupId) async {
    await _check();
    return of(personId, groupId);
  }

  @override
  Future<void> write(SavedPlans saved) async {
    await _check();
    written.add(saved);
    put(saved);
  }

  @override
  Future<void> clear(String personId, {String? groupId}) async {
    await _check();
    if (groupId == null) {
      cleared.add(personId);
      plans.remove(personId);
      return;
    }
    clearedGroups.add((personId: personId, groupId: groupId));
    plans[personId]?.remove(groupId);
    if (plans[personId]?.isEmpty ?? false) plans.remove(personId);
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
