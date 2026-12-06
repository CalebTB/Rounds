import 'dart:async';

import 'package:rounds/features/home/saved/saved_plans.dart';
import 'package:rounds/features/home/saved/saved_plans_store.dart';

/// Home's saved plans in memory, one per person, with every write and
/// clear kept for the tests to check. Set [failure] to make every call
/// throw, or [hold] to keep them waiting.
class FakeSavedPlansStore implements SavedPlansStore {
  final plans = <String, SavedPlans>{};
  final written = <SavedPlans>[];
  final cleared = <String>[];

  Object? failure;
  Completer<void>? hold;

  @override
  Future<SavedPlans?> read(String personId) async {
    await _check();
    return plans[personId];
  }

  @override
  Future<void> write(SavedPlans saved) async {
    await _check();
    written.add(saved);
    plans[saved.personId] = saved;
  }

  @override
  Future<void> clear(String personId) async {
    await _check();
    cleared.add(personId);
    plans.remove(personId);
  }

  Future<void> _check() async {
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
  }
}
